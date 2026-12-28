#!/usr/bin/env bash

opensearch_dashboards_dir="${HOME}/opensearch-dashboards"

PATH="${PATH:+${PATH}:}${opensearch_dashboards_dir}/bin"
export PATH

# -----------------------------------------------------------------------------
#
# The config file we provide uses several environment variables that must be
# defined.
# OpenSearch Dashboards configuration file supports environment variables, but
# it doesn't support setting a default value.
# We therefore have to make sure these are set.
#

# By default, verbose logging is off
DASHBOARDS_LOGGING_VERBOSE="${DASHBOARDS_LOGGING_VERBOSE:-false}"
export DASHBOARDS_LOGGING_VERBOSE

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
