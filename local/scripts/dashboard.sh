#!/usr/bin/env bash
# Sprint 6 — import the PFA attack dashboard into the Wazuh dashboard.
# The Wazuh install password was not retained, so rather than reset the
# internal 'admin' user (which filebeat/indexer authenticate as), we create a
# dedicated all_access user 'pfa' through the security API using the indexer
# admin certificate (mutual TLS, no password), store its password in
# secrets/dashboard.env (gitignored), and import local/wazuh/dashboard.ndjson
# through the saved-objects API as that user. Idempotent.
set -euo pipefail
root="$(cd "$(dirname "$0")/../.." && pwd)"
env_file="$root/secrets/dashboard.env"
ssh_wazuh() { bash "$root/local/scripts/lab-ssh.sh" 2213 "$@"; }

if [ -f "$env_file" ]; then . "$env_file"; else
  PFA_DASH_PW="$(openssl rand -hex 10)"
  { echo "PFA_DASH_USER=pfa"; echo "PFA_DASH_PW=$PFA_DASH_PW"; } > "$env_file"
  PFA_DASH_USER=pfa
fi
echo "dashboard user: $PFA_DASH_USER (password in secrets/dashboard.env)"

ssh_wazuh "cat > /tmp/dashboard.ndjson" < "$root/local/wazuh/dashboard.ndjson"

ssh_wazuh "sudo PFA_DASH_USER='$PFA_DASH_USER' PFA_DASH_PW='$PFA_DASH_PW' bash -s" <<'EOF'
set -e
C=/etc/wazuh-indexer/certs
# 1) create / update the all_access user via the security API (admin cert)
curl -s -k --cert $C/admin.pem --key $C/admin-key.pem \
  -H 'Content-Type: application/json' \
  -X PUT "https://127.0.0.1:9200/_plugins/_security/api/internalusers/$PFA_DASH_USER" \
  -d "{\"password\":\"$PFA_DASH_PW\",\"backend_roles\":[\"admin\"],\"opendistro_security_roles\":[\"all_access\"]}" \
  | grep -o '"status":"[A-Z]*"' || true
echo
# 2) import the saved objects through the dashboard into the user's PRIVATE
#    tenant. The global tenant maps to the .kibana system index, which the
#    OpenSearch system-index protection blocks even for all_access; the private
#    tenant index is not protected, so the import (and OSD's own migration of
#    the objects) succeeds there.
sleep 2
echo "[import -> private tenant]"
curl -s -k -u "$PFA_DASH_USER:$PFA_DASH_PW" \
  -H 'osd-xsrf: true' -H 'securitytenant: __user__' \
  --form file=@/tmp/dashboard.ndjson \
  "https://127.0.0.1:443/api/saved_objects/_import?overwrite=true" \
  | tr ',' '\n' | grep -E '"success"|"successCount"' | head
# 3) copy the migrated objects into the GLOBAL .kibana with the admin cert
#    (superadmin, which bypasses system-index protection) so every user sees
#    the dashboard, not just 'pfa'.
priv=$(curl -s -k --cert $C/admin.pem --key $C/admin-key.pem \
  "https://127.0.0.1:9200/_cat/indices/.kibana*pfa*?h=index" | tr -d ' ' | head -1)
echo "[reindex $priv -> .kibana (global)]"
curl -s -k --cert $C/admin.pem --key $C/admin-key.pem \
  -H 'Content-Type: application/json' -X POST "https://127.0.0.1:9200/_reindex?refresh=true" \
  -d "{\"source\":{\"index\":\"$priv\",\"query\":{\"bool\":{\"must_not\":[{\"term\":{\"type\":\"config\"}}]}}},\"dest\":{\"index\":\".kibana\"}}" \
  | tr ',' '\n' | grep -E '"created"|"updated"|"failures"' | head
EOF
echo "done — open https://10.10.30.10/app/dashboards and pick 'PFA — Detection des attaques (A1-A4)'"
