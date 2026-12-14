#!/bin/bash -e

run_directory="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$run_directory/oauth-client-discovery.sh"
unset run_directory

umask 0002
export GF_USERS_DEFAULT_THEME=light

: "${GF_PATHS_DATA:=/var/lib/grafana}"
: "${GF_PATHS_LOGS:=${GF_PATHS_DATA}/logs}"
: "${GF_PATHS_PLUGINS:=${GF_PATHS_DATA}/plugins}"
: "${GF_PATHS_PROVISIONING:=${GF_PATHS_DATA}/provisioning}"
: "${GF_PATHS_CONFIG:=${GF_PATHS_DATA}/grafana.ini}"
: "${DS_PROMETHEUS:=http://localhost:9090}"

mkdir -p "$GF_PATHS_DATA" "$GF_PATHS_LOGS" "$GF_PATHS_PLUGINS" "$GF_PATHS_PROVISIONING" "$GF_PATHS_DATA/dashboards" || true

# Paths this script creates itself. Existing PVC contents are deliberately left
# alone: a recursive chmod/chown would also follow hardlinks planted there.
runtime_paths=(
    "$GF_PATHS_DATA"
    "$GF_PATHS_LOGS"
    "$GF_PATHS_PLUGINS"
    "$GF_PATHS_PROVISIONING"
    "$GF_PATHS_DATA/dashboards"
)

# Prefer a writable config file on data volume for restricted OpenShift UIDs.
if [ ! -f "$GF_PATHS_CONFIG" ]; then
    if [ -r /etc/grafana/grafana.ini ]; then
        cp /etc/grafana/grafana.ini "$GF_PATHS_CONFIG"
    else
        : > "$GF_PATHS_CONFIG"
    fi
    runtime_paths+=("$GF_PATHS_CONFIG")
fi

# chmod has no no-follow mode, so an entry swapped for a symlink would be
# applied to its referent instead. Drop those rather than dereference them.
for i in "${!runtime_paths[@]}"; do
    if [ -L "${runtime_paths[$i]}" ]; then
        echo "Skipping symlinked Grafana path: ${runtime_paths[$i]}" >&2
        unset 'runtime_paths[i]'
    fi
done
runtime_paths=("${runtime_paths[@]}")

# Ensure the runtime paths are group-writable for OpenShift random UIDs (GID 0).
chmod g+rwX "${runtime_paths[@]}" 2>/dev/null || true

configure_generic_oauth

if [ -f /var/run/secrets/gce_oauth_key ]; then
 export GF_AUTH_GOOGLE_CLIENT_ID=$(cat /var/run/secrets/gce_oauth_key)
fi

if [ -f /var/run/secrets/gce_oauth_secret ]; then
 export GF_AUTH_GOOGLE_CLIENT_SECRET=$(cat /var/run/secrets/gce_oauth_secret)
fi

if [ ! -z ${GF_AWS_PROFILES+x} ]; then
    mkdir -p ~grafana/.aws/
    > ~grafana/.aws/credentials

    for profile in ${GF_AWS_PROFILES}; do
        access_key_varname="GF_AWS_${profile}_ACCESS_KEY_ID"
        secret_key_varname="GF_AWS_${profile}_SECRET_ACCESS_KEY"
        region_varname="GF_AWS_${profile}_REGION"

        if [ ! -z "${!access_key_varname}" -a ! -z "${!secret_key_varname}" ]; then
            echo "[${profile}]" >> ~grafana/.aws/credentials
            echo "aws_access_key_id = ${!access_key_varname}" >> ~grafana/.aws/credentials
            echo "aws_secret_access_key = ${!secret_key_varname}" >> ~grafana/.aws/credentials
            if [ ! -z "${!region_varname}" ]; then
                echo "region = ${!region_varname}" >> ~grafana/.aws/credentials
            fi
        fi
    done

    chmod 600 ~grafana/.aws/credentials
fi

if [ "z$DONT_COPY_STOCK_DASHBOARDS"  = "z" ]; then
  echo "Deleting existing provisioning"
    rm -rf "$GF_PATHS_PROVISIONING"/* || true

  echo "Deleting existing dashboards"
    rm -rf "$GF_PATHS_DATA/dashboards"/* || true

  echo "Copying stock provisioning"
    cp -R /tmp/provisioning/. "$GF_PATHS_PROVISIONING/"

  echo "Copying stock dashboards"
    # Keep providers disjoint so the general recursive reader cannot claim
    # customer dashboards before their stable folder UIDs are provisioned.
    mkdir -p "$GF_PATHS_DATA/dashboards/general"
    for stock_path in /tmp/dashboards/*; do
      case "$(basename "$stock_path")" in
        'Customer (k8s)'|'Customer (swarm)')
          cp -R "$stock_path" "$GF_PATHS_DATA/dashboards/"
          ;;
        *)
          cp -R "$stock_path" "$GF_PATHS_DATA/dashboards/general/"
          ;;
      esac
    done
fi

# Helm mounts grafana-alerting-provisioning as a directory (not subPath files
# under /tmp/provisioning/alerting). Copy after stock provisioning so Grafana's
# dest tree gets CPs/policies even when KOTS left those subPaths off the STS.
copy_helm_alerting_provisioning() {
  local src_dir="/var/run/grafana-alerting-provisioning"
  local dest_dir="$GF_PATHS_PROVISIONING/alerting"
  local f src
  if [ ! -d "$src_dir" ]; then
    return 0
  fi
  mkdir -p "$dest_dir"
  for f in customer-contact-points.yaml customer-notification-policies.yaml; do
    src=""
    # Kubernetes ConfigMap mounts are a projected dir: named files are
    # symlinks into ..data/. -e follows those; fall back to ..data/$f.
    if [ -e "$src_dir/$f" ]; then
      src="$src_dir/$f"
    elif [ -e "$src_dir/..data/$f" ]; then
      src="$src_dir/..data/$f"
    else
      continue
    fi
    cp -L "$src" "$dest_dir/$f"
    echo "Copied Helm alerting provisioning $f"
  done
}
copy_helm_alerting_provisioning

# Kubernetes-only customer starter alerts. Docker Swarm (env unset) must not
# load or tombstone Customer Alerts (k8s) rules. Helm sets the flag to "true"
# or "false" explicitly. "false" copies deleteRules so grafana.db drops the
# previously provisioned UIDs; removing the YAML alone leaves file-provenance
# rules in place.
k8s_alerts_src="/tmp/k8s-alerting/customer-k8s-alerts.yaml"
k8s_alerts_delete_src="/tmp/k8s-alerting/customer-k8s-alerts-delete.yaml"
k8s_alerts_dest="$GF_PATHS_PROVISIONING/alerting/customer-k8s-alerts.yaml"
k8s_alerts_delete_dest="$GF_PATHS_PROVISIONING/alerting/customer-k8s-alerts-delete.yaml"
mkdir -p "$GF_PATHS_PROVISIONING/alerting"
rm -f "$k8s_alerts_dest" "$k8s_alerts_delete_dest"
case "${PCA_ENABLE_K8S_CUSTOMER_ALERTS:-}" in
  true)
    if [ -f "$k8s_alerts_src" ]; then
      cp "$k8s_alerts_src" "$k8s_alerts_dest"
    fi
    ;;
  false)
    if [ -f "$k8s_alerts_delete_src" ]; then
      cp "$k8s_alerts_delete_src" "$k8s_alerts_delete_dest"
    fi
    ;;
esac

install_grafana_ca_bundle() {
  local ca_file="/var/run/secrets/grafana-ca/ca.crt"
  local bundle="/tmp/grafana-ca-bundle.crt"
  local sys_ca="/etc/ssl/certs/ca-certificates.crt"
  if [ ! -f "$ca_file" ]; then
    return 0
  fi
  if [ ! -s "$ca_file" ]; then
    echo "Grafana CA certificate file is empty" >&2
    exit 1
  fi
  if ! grep -q "BEGIN CERTIFICATE" "$ca_file"; then
    echo "Grafana CA certificate is missing a PEM BEGIN CERTIFICATE header" >&2
    exit 1
  fi
  if grep -q "PRIVATE KEY" "$ca_file"; then
    echo "Grafana CA certificate file must not contain a private key" >&2
    exit 1
  fi
  if command -v openssl >/dev/null 2>&1; then
    if ! openssl x509 -in "$ca_file" -noout >/dev/null 2>&1; then
      echo "Grafana CA certificate failed X.509 parsing" >&2
      exit 1
    fi
  fi
  if [ -f "$sys_ca" ]; then
    cat "$sys_ca" "$ca_file" > "$bundle"
  else
    cp "$ca_file" "$bundle"
  fi
  chmod 0644 "$bundle"
  export SSL_CERT_FILE="$bundle"
}

install_grafana_ca_bundle

# Restage $__file secrets as grafana-owned 0400 copies before gosu. Kubernetes
# fsGroup 472 is only a supplemental group; gosu grafana drops those, and the
# Debian grafana postinst would otherwise allocate a dynamic GID. The image
# pins grafana to 472:472, and these copies remain readable after privilege drop
# even if the mount stays root:472 mode 0440.
GRAFANA_FILE_SECRET_DIR=/tmp/grafana-file-secrets
mkdir -p "$GRAFANA_FILE_SECRET_DIR"
chmod 0700 "$GRAFANA_FILE_SECRET_DIR"
if [ "$(id -u)" = "0" ]; then
  chown grafana:grafana "$GRAFANA_FILE_SECRET_DIR"
fi

stage_grafana_file_secret() {
  local src="$1"
  local name="$2"
  local env_name="$3"
  local dest tmp
  if [ ! -e "$src" ]; then
    return 0
  fi
  if [ ! -r "$src" ]; then
    echo "Grafana secret file is not readable: $src" >&2
    exit 1
  fi
  dest="${GRAFANA_FILE_SECRET_DIR}/${name}"
  # A previous non-root start left dest mode 0400. cp cannot open it for
  # write; replace via a temp file in this writable directory instead.
  tmp="${dest}.tmp.$$"
  rm -f "$tmp" "$dest"
  cp "$src" "$tmp"
  chmod 0400 "$tmp"
  if [ "$(id -u)" = "0" ]; then
    chown grafana:grafana "$tmp"
  fi
  mv -f "$tmp" "$dest"
  export "${env_name}=\$__file{${dest}}"
}

stage_grafana_file_secret /var/run/secrets/grafana-smtp/password smtp-password GF_SMTP_PASSWORD
stage_grafana_file_secret /var/run/secrets/grafana-security/secret-key secret-key GF_SECURITY_SECRET_KEY

# Grafana expands every $__file{path} in env and grafana.ini at startup. If
# the ConfigMap or a leftover PVC grafana.ini points at a Secret that is not
# mounted yet, drop the expander instead of CrashLoopBackOff.
drop_missing_file_expander_env() {
  local env_name="$1"
  local val path
  eval "val=\"\${${env_name}-}\""
  case "$val" in
    '$__file{'*)
      path="${val#\$__file\{}"
      path="${path%\}}"
      if [ -n "$path" ] && [ ! -e "$path" ]; then
        unset "$env_name"
      fi
      ;;
  esac
}

strip_missing_file_expanders_from_ini() {
  local ini="$1"
  local tmp line path
  if [ ! -f "$ini" ] || [ ! -w "$ini" ]; then
    return 0
  fi
  tmp="${ini}.tmp.$$"
  : > "$tmp"
  while IFS= read -r line || [ -n "$line" ]; do
    path=""
    case "$line" in
      *'$__file{'*)
        path="${line#*\$__file\{}"
        path="${path%%\}*}"
        if [ -n "$path" ] && [ ! -e "$path" ]; then
          continue
        fi
        ;;
    esac
    printf '%s\n' "$line" >> "$tmp"
  done < "$ini"
  mv -f "$tmp" "$ini"
}

drop_missing_file_expander_env GF_SMTP_PASSWORD
drop_missing_file_expander_env GF_SECURITY_SECRET_KEY
strip_missing_file_expanders_from_ini "$GF_PATHS_CONFIG"

# Migrate legacy Prometheus datasource UID -> 'prometheus' everywhere it is referenced.
if [ -f "$GF_PATHS_DATA/grafana.db" ] && command -v sqlite3 >/dev/null 2>&1; then
    OLD_PROM_UID=$(sqlite3 "$GF_PATHS_DATA/grafana.db" \
        "SELECT uid FROM data_source WHERE name='Prometheus' AND uid != 'prometheus' LIMIT 1;" \
        2>/dev/null || true)

    if [ -n "$OLD_PROM_UID" ]; then
        echo "Migrating Prometheus datasource UID '$OLD_PROM_UID' -> 'prometheus'"
        # Escape single quotes for safe embedding in the SQL literal.
        OLD_PROM_UID_SQL=${OLD_PROM_UID//\'/\'\'}
        sqlite3 "$GF_PATHS_DATA/grafana.db" <<SQL || true
BEGIN;
UPDATE alert_rule
   SET data = REPLACE(data, '"datasourceUid":"${OLD_PROM_UID_SQL}"', '"datasourceUid":"prometheus"')
 WHERE data LIKE '%"datasourceUid":"${OLD_PROM_UID_SQL}"%';
UPDATE alert_rule_version
   SET data = REPLACE(data, '"datasourceUid":"${OLD_PROM_UID_SQL}"', '"datasourceUid":"prometheus"')
 WHERE data LIKE '%"datasourceUid":"${OLD_PROM_UID_SQL}"%';
UPDATE dashboard
   SET data = REPLACE(data, '"uid":"${OLD_PROM_UID_SQL}"', '"uid":"prometheus"')
 WHERE data LIKE '%"uid":"${OLD_PROM_UID_SQL}"%';
UPDATE library_element
   SET model = REPLACE(model, '"uid":"${OLD_PROM_UID_SQL}"', '"uid":"prometheus"')
 WHERE model LIKE '%"uid":"${OLD_PROM_UID_SQL}"%';
UPDATE data_source SET uid='prometheus' WHERE uid='${OLD_PROM_UID_SQL}';
COMMIT;
SQL
    fi
fi

grafana_args=(
    --homepath=/usr/share/grafana
    --config="$GF_PATHS_CONFIG"
    cfg:default.log.mode="console"
    cfg:default.paths.data="$GF_PATHS_DATA"
    cfg:default.paths.logs="$GF_PATHS_LOGS"
    cfg:default.paths.plugins="$GF_PATHS_PLUGINS"
    cfg:default.paths.provisioning="$GF_PATHS_PROVISIONING"
    "$@"
)

# Existing Docker/Swarm volumes may still be owned by a Debian-dynamic
# grafana UID/GID from before this image pinned 472:472. A recursive
# chown of the volume is unsafe (hardlinks/symlinks), so only migrate
# regular files with nlink 1 and directories, never following links or
# crossing devices.
migrate_grafana_volume_ownership() {
    local db="$GF_PATHS_DATA/grafana.db"
    local old_uid old_gid target_uid target_gid root path
    local -A seen_roots
    [ "$(id -u)" = "0" ] || return 0
    id grafana >/dev/null 2>&1 || return 0
    [ -f "$db" ] || return 0
    [ ! -L "$db" ] || return 0
    command -v find >/dev/null 2>&1 || return 0
    old_uid="$(stat -c '%u' "$db")"
    old_gid="$(stat -c '%g' "$db")"
    target_uid="$(id -u grafana)"
    target_gid="$(id -g grafana)"
    if [ "$old_uid" = "$target_uid" ] && [ "$old_gid" = "$target_gid" ]; then
        return 0
    fi
    echo "Migrating Grafana volume ownership from ${old_uid}:${old_gid} to ${target_uid}:${target_gid}"
    for root in "$GF_PATHS_DATA" "$GF_PATHS_LOGS" "$GF_PATHS_PLUGINS"; do
        [ -n "$root" ] || continue
        [ -d "$root" ] || continue
        [ ! -L "$root" ] || continue
        [ -z "${seen_roots[$root]+x}" ] || continue
        seen_roots["$root"]=1
        while IFS= read -r -d '' path; do
            [ -n "$path" ] || continue
            [ ! -L "$path" ] || continue
            chown -h grafana:grafana "$path" || true
        done < <(find "$root" -xdev \( \
            \( -type d -uid "$old_uid" \) -o \
            \( -type f -uid "$old_uid" -links 1 \) \
        \) -print0 2>/dev/null)
    done
}

if [ "$(id -u)" = "0" ]; then
    # Fix ownership of the paths created as root before dropping to grafana
    # user. -h keeps a symlinked entry from redirecting the change.
    chown -h grafana:grafana "${runtime_paths[@]}" 2>/dev/null || true
    migrate_grafana_volume_ownership
    exec gosu grafana /usr/share/grafana/bin/grafana-server "${grafana_args[@]}"
else
    exec /usr/share/grafana/bin/grafana-server "${grafana_args[@]}"
fi
