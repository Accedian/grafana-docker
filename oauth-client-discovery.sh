#!/usr/bin/env bash

valid_oidc_client_id() {
    local client_id="$1"
    [[ "$client_id" =~ ^[A-Za-z0-9._:@-]{1,512}$ ]]
}

valid_https_url_without_query_or_fragment() {
    local url="$1"
    [[ "$url" =~ ^https://[^/?#[:space:]]+(/[^?#[:space:]]*)?$ ]]
}

percent_encode_uri_component() {
    local value="$1"
    local encoded=""
    local character
    local escaped
    local i
    local LC_ALL=C

    for ((i = 0; i < ${#value}; i++)); do
        character="${value:i:1}"
        case "$character" in
            [A-Za-z0-9.~_-]) encoded+="$character" ;;
            *)
                printf -v escaped '%%%02X' "'$character"
                encoded+="$escaped"
                ;;
        esac
    done

    printf '%s' "$encoded"
}

oidc_discovery_response_max_bytes=65536

fetch_bounded_oidc_discovery_response() {
    local output_file="$1"
    shift
    local -a pipeline_status

    curl "$@" |
        head -c "$((oidc_discovery_response_max_bytes + 1))" > "$output_file"
    pipeline_status=("${PIPESTATUS[@]}")
    (( pipeline_status[0] == 0 && pipeline_status[1] == 0 ))
}

resolve_generic_oauth_client_id() {
    if [ "${GF_AUTH_GENERIC_OAUTH_ENABLED,,}" != "true" ]; then
        return
    fi

    if [ -n "${GF_AUTH_GENERIC_OAUTH_CLIENT_ID:-}" ]; then
        if ! valid_oidc_client_id "$GF_AUTH_GENERIC_OAUTH_CLIENT_ID"; then
            echo "Configured Grafana OAuth client ID has an invalid format" >&2
            return 1
        fi
    fi

    # The manual Swarm renderer supplies these IDs from verified root metadata.
    local organization_id="${GRAFANA_OAUTH_DEPLOYMENT_ORG_ID:-}"
    local project_id="${GRAFANA_OAUTH_DEPLOYMENT_PROJECT_ID:-}"
    if [ -n "$organization_id$project_id" ]; then
        if [ -z "${GF_AUTH_GENERIC_OAUTH_CLIENT_ID:-}" ] ||
            [ -n "${GRAFANA_OAUTH_CLIENT_ID_DISCOVERY_URL:-}" ]; then
            echo "Explicit Grafana deployment identity requires a static client ID without discovery" >&2
            return 1
        fi
        configure_deployment_oauth_policy "$organization_id" "$project_id"
        return
    fi

    local discovery_url="${GRAFANA_OAUTH_CLIENT_ID_DISCOVERY_URL:-}"
    local root_host="${GRAFANA_OAUTH_CLIENT_ID_DISCOVERY_HOST:-${GF_SERVER_DOMAIN:-}}"
    local application="${GRAFANA_OAUTH_CLIENT_ID_DISCOVERY_APPLICATION:-}"
    local timeout_seconds="${GRAFANA_OAUTH_CLIENT_ID_DISCOVERY_TIMEOUT_SECONDS:-900}"
    local retry_seconds=5
    local nginx_port="${GRAFANA_OAUTH_CLIENT_ID_DISCOVERY_NGINX_HTTPS_PORT:-}"
    local ca_file="${GRAFANA_OAUTH_CLIENT_ID_DISCOVERY_CA_FILE:-}"
    local -a transport_args=()

    if [[ ! "$discovery_url" =~ ^https://([A-Za-z0-9.-]+)(:([0-9]{1,5}))?(/[^[:space:]?#]*)?$ ]]; then
        echo "Grafana discovery requires an HTTPS DNS or IPv4 URL without credentials, query or fragment" >&2
        return 1
    fi
    local url_host="${BASH_REMATCH[1]}"
    local url_port="${BASH_REMATCH[3]:-443}"
    if (( 10#$url_port < 1 || 10#$url_port > 65535 )); then
        echo "Invalid discovery HTTPS URL port" >&2
        return 1
    fi

    if [ -n "$nginx_port" ]; then
        if [[ ! "$nginx_port" =~ ^[1-9][0-9]{0,4}$ ]] || (( nginx_port > 65535 )); then
            echo "Invalid internal nginx discovery transport configuration" >&2
            return 1
        fi
        transport_args+=(--noproxy '*' --connect-to "$url_host:$url_port:nginx-service:$nginx_port")
    fi
    if [ -n "$ca_file" ]; then
        if [ ! -f "$ca_file" ] || [ ! -r "$ca_file" ]; then
            echo "Grafana discovery CA bundle is missing or unreadable" >&2
            return 1
        fi
        # Uploaded public certificates may omit the optional server CA bundle.
        if [ -s "$ca_file" ]; then
            transport_args+=(--cacert "$ca_file")
        fi
    fi

    if [ -z "$discovery_url" ] || [ -z "$root_host" ] || [ -z "$application" ]; then
        echo "Grafana OAuth requires a client ID or complete client ID discovery configuration" >&2
        return 1
    fi
    if [[ ! "$root_host" =~ ^[A-Za-z0-9.-]+(:[0-9]{1,5})?$ ]]; then
        echo "Grafana root tenant-info host is invalid" >&2
        return 1
    fi
    if [[ ! "$timeout_seconds" =~ ^[1-9][0-9]{0,4}$ ]]; then
        echo "Grafana OAuth client ID discovery timeout must be between 1 and 99999 seconds" >&2
        return 1
    fi

    local deadline=$((SECONDS + timeout_seconds))
    local remaining_seconds
    local request_timeout_seconds
    local resolved_client_id=""
    local response_file
    local response_size
    local response_complete

    if ! response_file="$(mktemp)"; then
        echo "Unable to create a temporary file for Grafana OAuth client discovery" >&2
        return 1
    fi

    echo "Waiting for the Grafana public OAuth client to be provisioned"
    while (( SECONDS < deadline )); do
        remaining_seconds=$((deadline - SECONDS))
        request_timeout_seconds=10
        if (( remaining_seconds < request_timeout_seconds )); then
            request_timeout_seconds=$remaining_seconds
        fi

        response_complete=false
        # Curl must reject redirects even if their body resembles tenant-info.
        # A zero redirect budget fails before following the first Location.
        if fetch_bounded_oidc_discovery_response "$response_file" \
            "${transport_args[@]}" \
            --proto '=https' \
            --fail \
            --silent \
            --location \
            --max-redirs 0 \
            --connect-timeout 5 \
            --max-time "$request_timeout_seconds" \
            --max-filesize "$oidc_discovery_response_max_bytes" \
            --header "Host: $root_host" \
            --header "X-Forwarded-Server: $root_host" \
            --header "Accept: application/vnd.api+json" \
            "$discovery_url"; then
            response_complete=true
        fi

        response_size="$(wc -c < "$response_file")"
        if (( response_size > oidc_discovery_response_max_bytes )); then
            echo "Grafana OAuth client discovery response exceeds" \
                "${oidc_discovery_response_max_bytes} bytes; retrying" >&2
        elif [ "$response_complete" = true ]; then
            resolved_client_id="$(jq --exit-status --raw-output \
                --arg application "$application" '
                select(.data.type == "tenant-info")
                | select((.data.attributes.tenantId | ascii_downcase) == "aaa_root")
                | select(.data.attributes.zitadelAuth == true)
                | .data.attributes.zitadelConfig.clients
                | select(type == "array")
                | map(select(.name == $application))
                | select(length == 1)
                | .[0]
                | select(.appId | type == "string" and length > 0)
                | .clientId
                | select(type == "string" and length > 0)
                ' "$response_file" 2>/dev/null)" || resolved_client_id=""
            if valid_oidc_client_id "$resolved_client_id"; then
                if [ -n "${GF_AUTH_GENERIC_OAUTH_CLIENT_ID:-}" ] &&
                    [ "$GF_AUTH_GENERIC_OAUTH_CLIENT_ID" != "$resolved_client_id" ]; then
                    rm -f "$response_file"
                    echo "Configured Grafana client ID does not match root discovery" >&2
                    return 1
                fi
                if ! configure_discovered_deployment_policy "$response_file"; then
                    echo "Root Grafana deployment identity is unavailable; retrying" >&2
                else
                    rm -f "$response_file"
                    export GF_AUTH_GENERIC_OAUTH_CLIENT_ID="$resolved_client_id"
                    echo "Grafana public OAuth client ID resolved"
                    return
                fi
            fi
            echo "Grafana OAuth client discovery has not returned a valid client ID; retrying" >&2
        fi

        remaining_seconds=$((deadline - SECONDS))
        if (( remaining_seconds <= 0 )); then
            break
        fi
        if (( remaining_seconds < retry_seconds )); then
            sleep "$remaining_seconds"
        else
            sleep "$retry_seconds"
        fi
    done

    rm -f "$response_file"
    echo "Timed out waiting for the Grafana public OAuth client" >&2
    return 1
}

configure_discovered_deployment_policy() {
    local identity organization_id project_id
    identity="$(jq -er '
        .data.attributes.zitadelConfig
        | .organizationId as $org
        | [.projects[] | select(.name == "Analytics")]
        | select(length == 1)
        | [$org, .[0].projectId]
        | select(all(.[]; type == "string" and test("^[0-9]{1,64}$")))
        | @tsv' "$1" 2>/dev/null)" || return 1
    IFS=$'\t' read -r organization_id project_id <<< "$identity"
    configure_deployment_oauth_policy "$organization_id" "$project_id"
}

configure_deployment_oauth_policy() {
    local organization_id="$1" project_id="$2"
    # IDs are validated numeric values, never caller-selected JMESPath text.
    if [[ ! "$organization_id" =~ ^[0-9]{1,64}$ || ! "$project_id" =~ ^[0-9]{1,64}$ ]]; then
        echo "Invalid Grafana deployment organization or project ID" >&2
        return 1
    fi
    local project_roles="\"urn:zitadel:iam:org:project:${project_id}:roles\""
    local organization_key="\"${organization_id}\""
    local owner_claim='"urn:zitadel:iam:user:resourceowner:id"'
    local admin_grant="$project_roles.\"skylight-admin\".$organization_key"
    local admitted="$owner_claim == '$organization_id' && type($admin_grant) == 'string' && $admin_grant != ''"
    export GF_AUTH_GENERIC_OAUTH_GROUPS_ATTRIBUTE_PATH="$admitted && ['pca-deployment-member'] || \`[]\`"
    export GF_AUTH_GENERIC_OAUTH_ALLOWED_GROUPS=pca-deployment-member
    export GF_AUTH_GENERIC_OAUTH_ALLOW_ASSIGN_GRAFANA_ADMIN=false
    export GF_AUTH_GENERIC_OAUTH_ID_TOKEN_ATTRIBUTE_NAME=__disabled_id_token
    export GF_USERS_AUTO_ASSIGN_ORG_ROLE=Viewer
    export GF_AUTH_GENERIC_OAUTH_SCOPES="${GF_AUTH_GENERIC_OAUTH_SCOPES:-openid profile email} urn:zitadel:iam:user:resourceowner urn:zitadel:iam:org:project:id:${project_id}:aud urn:zitadel:iam:org:projects:roles"

    if [ "${GRAFANA_OAUTH_DEPLOYMENT_ADMIN_ROLE_ENABLED:-false}" = true ]; then
        export GF_AUTH_GENERIC_OAUTH_ROLE_ATTRIBUTE_PATH="$admitted && 'Admin' || \`null\`"
        export GF_AUTH_GENERIC_OAUTH_SKIP_ORG_ROLE_SYNC=false
        export GF_AUTH_GENERIC_OAUTH_ROLE_ATTRIBUTE_STRICT=true
    fi
}

configure_generic_oauth_signout_redirect() {
    if [ "${GF_AUTH_GENERIC_OAUTH_ENABLED,,}" != "true" ]; then
        return
    fi

    local client_id="${GF_AUTH_GENERIC_OAUTH_CLIENT_ID:-}"
    local end_session_url="${GRAFANA_OAUTH_END_SESSION_URL:-}"
    local post_logout_redirect_url="${GRAFANA_OAUTH_POST_LOGOUT_REDIRECT_URL:-}"

    if ! valid_oidc_client_id "$client_id"; then
        echo "Grafana OAuth sign-out requires a valid public client ID" >&2
        return 1
    fi
    if ! valid_https_url_without_query_or_fragment "$end_session_url"; then
        echo "Grafana OAuth end-session URL must be an HTTPS URL without a query or fragment" >&2
        return 1
    fi
    if ! valid_https_url_without_query_or_fragment "$post_logout_redirect_url"; then
        echo "Grafana OAuth post-logout redirect URL must be an HTTPS URL without a query or fragment" >&2
        return 1
    fi

    export GF_AUTH_GENERIC_OAUTH_SIGNOUT_REDIRECT_URL="${end_session_url}?client_id=$(percent_encode_uri_component "$client_id")&post_logout_redirect_uri=$(percent_encode_uri_component "$post_logout_redirect_url")"
}

configure_generic_oauth() {
    local enabled="${GF_AUTH_GENERIC_OAUTH_ENABLED:-false}"
    if [ "${enabled,,}" != "true" ]; then
        return 0
    fi

    case "${GRAFANA_OAUTH_DEPLOYMENT_ADMIN_ROLE_ENABLED:-false}" in
        true|false) ;;
        *) echo "Invalid Grafana deployment-admin role mapping setting" >&2; return 1 ;;
    esac

    # Standard Generic OAuth is owned by Grafana, not this managed root flow.
    # Any nonempty managed setting opts in, so partial configuration fails closed.
    local setting
    local managed="${GRAFANA_OAUTH_DEPLOYMENT_ADMIN_ROLE_ENABLED:-false}"
    for setting in ${!GRAFANA_OAUTH_CLIENT_ID_DISCOVERY_@} \
        GRAFANA_OAUTH_END_SESSION_URL GRAFANA_OAUTH_POST_LOGOUT_REDIRECT_URL \
        GRAFANA_OAUTH_DEPLOYMENT_ORG_ID GRAFANA_OAUTH_DEPLOYMENT_PROJECT_ID; do
        if [ -n "${!setting:-}" ]; then
            managed=true
            break
        fi
    done
    if [ "$managed" != true ]; then
        return 0
    fi

    resolve_generic_oauth_client_id || return
    configure_generic_oauth_signout_redirect
}
