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
DASHBOARDS_LOGGING_VERBOSE="${DASHBOARD_LOGGING_VERBOSE:-false}"
export DASHBOARDS_LOGGING_VERBOSE

DASHBOARDS_HOST="${DASHBOARDS_HOST:-0.0.0.0}"
export DASHBOARDS_HOST

DASHBOARDS_PORT="${DASHBOARDS_PORT:-"${PORT:-}"}"
export DASHBOARDS_PORT

if [[ -n "${OPENSEARCH_URL:-}" ]]; then
	default_endpoint="${OPENSEARCH_URL}"

	# Remove potentially present user:pass@ from URL
	_regex='^([a-zA-Z][a-zA-Z0-9+.-]*://)[^/?#]*@(.*)$'

	if [[ "${OPENSEARCH_URL}" =~ $_regex ]]; then
		printf -v default_endpoint "%s%s" \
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
	default_username="${_userinfo%%:*}"
	default_password=""

	if [[ "${_userinfo}" == *:* ]]; then
		default_password="${_userinfo#*:}"
	fi
fi

# Set mandatory env var to the user-provided value.
# When unset or blank, try to fallback on the default values retrieved from
# OPENSEARCH_URL
OPENSEARCH_ENDPOINT="${OPENSEARCH_ENDPOINT:-"${default_endpoint:-}"}"
OPENSEARCH_USERNAME="${OPENSEARCH_USERNAME:-"${default_username:-}"}"
OPENSEARCH_PASSWORD="${OPENSEARCH_PASSWORD:-"${default_password:-}"}"

#_missing=()
#[[ -n "${OPENSEARCH_ENDPOINT}" ]] || _missing+=( OPENSEARCH_ENDPOINT )
#[[ -n "${OPENSEARCH_USERNAME}" ]] || _missing+=( OPENSEARCH_USERNAME )
#[[ -n "${OPENSEARCH_PASSWORD}" ]] || _missing+=( OPENSEARCH_PASSWORD )

#if (( ${#_missing[@]} > 0 )); then
#	{
#		printf 'FATAL: Missing OpenSearch configuration:\n'
#		printf '  - %s\n' "${_missing[@]}"
#		printf '\nSet these variables explicitly, or provide an OPENSEARCH_URL\n'
#		printf 'containing an endpoint, username, and password.\n'
#	} >&2
#	exit 12
#fi

#unset _missing

#export OPENSEARCH_ENDPOINT
#export OPENSEARCH_USERNAME
#export OPENSEARCH_PASSWORD

[[ -n "${OPENSEARCH_ENDPOINT}" ]] && export OPENSEARCH_ENDPOINT
[[ -n "${OPENSEARCH_USERNAME}" ]] && export OPENSEARCH_USERNAME
[[ -n "${OPENSEARCH_PASSWORD}" ]] && export OPENSEARCH_PASSWORD
