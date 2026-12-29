#!/usr/bin/env bash

opensearch_dashboards_dir="${HOME}/opensearch-dashboards"
config_dir="${opensearch_dashboards_dir}/config"
config_file="${config_dir}/opensearch_dashboards.yml"

PATH="${PATH:+${PATH}:}${opensearch_dashboards_dir}/bin"
export PATH

# -----------------------------------------------------------------------------

if [[ -f "${config_file}" ]]; then
	# User provided their own config file.
	# Do nothing.
	:
else
	# Search other locations for a user-provided config file.
	_conf="$( find "${HOME}" -type f -name "opensearch_dashboards.yml" \
				-print -quit )"

	if [[ -n "${_conf}" ]]; then
		# User provided their own config file, but it's not in the appropriate
		# directory. Let's link it.
		ln --symbolic --force --no-dereference -- "${_conf}" "${config_file}"
	fi
fi

if [[ ! -f "${config_file}" ]]; then
	# Config file still doesn't exist, let's create it from fragments:
	(
		config_tmp="$( mktemp "${config_file}.XXXXXX" )" || exit 1
		trap 'rm --force -- "${config_tmp}"' EXIT

		# We always provide defaults via opensearch_dashboards.base.yml file.
		# Some options can be customized via environment variables.
		cat -- "${config_dir}/opensearch_dashboards.base.yml" \
			> "${config_tmp}" \
			|| exit 1

		mv -- "${config_tmp}" "${config_file}" \
			|| exit 1
	) || {
		printf "%s\n" "ERROR: Unable to assemble OpenSearch Dashboards configuration." \
			>&2
		exit 1
	}
fi

# -----------------------------------------------------------------------------
#
# OpenSearch Dashboards configuration file supports environment variables, but
# it doesn't support setting a default value.
# We therefore make our best to provide default values when env var are not
# set.
# User-provided configuration file can use these too, if they want to.
#

# By default, verbose logging is off
DASHBOARDS_LOG_VERBOSE="${DASHBOARDS_LOG_VERBOSE:-false}"
export DASHBOARDS_LOG_VERBOSE

# Host:
DASHBOARDS_HOST="${DASHBOARDS_HOST:-0.0.0.0}"
export DASHBOARDS_HOST

# Port:
DASHBOARDS_PORT="${DASHBOARDS_PORT:-"${PORT:-}"}"
export DASHBOARDS_PORT

# OpenSearch database endpoint, username and password.
# OPENSEARCH_ENDPOINT must be set and not empty
# OPENSEARCH_USERNAME and OPENSEARCH_PASSWORD must be set, but can be empty.
# When one of these conditions is not met, fallback on OPENSEARCH_URL (if set)
if [[ ( -z "${OPENSEARCH_ENDPOINT:-}" ||
		! -v OPENSEARCH_USERNAME ||
		! -v OPENSEARCH_PASSWORD ) &&
		-n "${OPENSEARCH_URL}" ]]
then
	endpoint="${OPENSEARCH_URL}"

	# Remove potentially present user:pass@ from URL
	_regex='^([a-zA-Z][a-zA-Z0-9+.-]*://)[^/?#]*@(.*)$'

	if [[ "${OPENSEARCH_URL}" =~ $_regex ]]; then
		printf -v endpoint "%s%s" \
			"${BASH_REMATCH[1]}" "${BASH_REMATCH[2]}"
	fi

	# Parse OPENSEARCH_URL to retrieve USERNAME and PASSWORD

	# Extract authority (RFC 3986, §3.2)
	# https://www.rfc-editor.org/rfc/rfc3986#section-3.2
	_authority="${OPENSEARCH_URL#*://}"
	_authority="${_authority%%[/?#]*}"

	# Extract the optional userinfo (RFC 3986, §3.2.1)
	# https://www.rfc-editor.org/rfc/rfc3986#section-3.2.1
	_userinfo=""
	if [[ "${_authority}" == *@* ]]; then
		_userinfo="${_authority%@*}"
	fi

	# Split userinfo into username and password
	username="${_userinfo%%:*}"
	password=""

	if [[ "${_userinfo}" == *:* ]]; then
		password="${_userinfo#*:}"
	fi

	OPENSEARCH_ENDPOINT="${endpoint}"
	OPENSEARCH_USERNAME="${username}"
	OPENSEARCH_PASSWORD="${password}"
fi

export OPENSEARCH_ENDPOINT
export OPENSEARCH_USERNAME
export OPENSEARCH_PASSWORD

# If one of the above is still not set, OpenSearch Dashboards will fail to
# start, which is what we want.
