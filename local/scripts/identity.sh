#!/usr/bin/env bash
# Sprint 5 (identity and access). Deploys Keycloak + oauth2-proxy in front of both apps.
# Usage: identity.sh <command>
#   secrets      generate the lab secrets (once) into secrets/identity.env
#   ca           create the lab CA and server certificates (secrets/ca/)
#   server       deploy Keycloak + HR portal proxy on the server VM (10.10.20.10)
#   wazuh        install the Keycloak rules on Wazuh and point the server agent at the log
#   client       install the lab CA in the client's trust store (10.10.10.10)
#   cloud-app    redeploy the cloud app in its AFTER form (Portail Finance, proxy-only)
#   cloud-proxy  deploy the Finance portal proxy on the cloud gateway (10.20.1.10)
#   local        = ca + server + wazuh + client   (no AWS needed)
#   cloud        = cloud-app + cloud-proxy        (needs the cloud site up and the tunnel)
#   down-after   stop the AFTER server stack (leaves the BEFORE app in place)
set -euo pipefail
root="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$root"
env_file="$root/secrets/identity.env"

ssh_server() { bash "$root/local/scripts/lab-ssh.sh" 2210 "$@"; }
ssh_client() { bash "$root/local/scripts/lab-ssh.sh" 2211 "$@"; }
ssh_wazuh()  { bash "$root/local/scripts/lab-ssh.sh" 2213 "$@"; }

alnum() { LC_ALL=C tr -dc 'A-Za-z0-9' < /dev/urandom | head -c "$1"; }

gen_secrets() {
  [ -f "$env_file" ] && { echo "secrets already present in $env_file"; return; }
  umask 077
  {
    echo "KC_ADMIN=admin"
    echo "KC_ADMIN_PASSWORD=$(alnum 16)"
    echo "RH_CLIENT_SECRET=$(openssl rand -hex 32)"
    echo "FIN_CLIENT_SECRET=$(openssl rand -hex 32)"
    echo "RH_COOKIE_SECRET=$(openssl rand -base64 24)"
    echo "FIN_COOKIE_SECRET=$(openssl rand -base64 24)"
    echo "PW_EMPLOYEE=$(alnum 12)"
    echo "PW_FINANCE=$(alnum 12)"
    echo "PW_ADMIN=$(alnum 12)"
  } > "$env_file"
  . "$env_file"
  cat > "$root/secrets/identity-credentials.txt" <<EOF
PFA lab identities (Sprint 5). All users must enrol a TOTP app at first login.
Keycloak admin : admin / $KC_ADMIN_PASSWORD   (https://sso.pfa.lab/admin)

user    role       password        rh.pfa.lab   finance.pfa.lab
amina   employee   $PW_EMPLOYEE   yes          NO (refused)
samir   finance    $PW_FINANCE   yes          yes
rachid  admin      $PW_ADMIN   yes          yes
EOF
  echo "generated $env_file and secrets/identity-credentials.txt"
}

require_secrets() { [ -f "$env_file" ] || gen_secrets; . "$env_file"; }

render_realm() { # -> stdout
  sed -e "s|@RH_SECRET@|$RH_CLIENT_SECRET|" \
      -e "s|@FIN_SECRET@|$FIN_CLIENT_SECRET|" \
      -e "s|@PW_EMPLOYEE@|$PW_EMPLOYEE|" \
      -e "s|@PW_FINANCE@|$PW_FINANCE|" \
      -e "s|@PW_ADMIN@|$PW_ADMIN|" \
      "$root/local/keycloak/realm-pfa.template.json"
}

deploy_server() {
  require_secrets
  [ -f "$root/secrets/ca/lab-server.key" ] || bash "$root/local/ca/make-ca.sh"
  local stage; stage="$(mktemp -d)"; trap 'rm -rf "$stage"' RETURN
  mkdir -p "$stage/app" "$stage/local/server/ca" "$stage/local/server/import"
  cp -r "$root/app/." "$stage/app/"; rm -rf "$stage/app/__pycache__"
  cp "$root/local/server/compose.after.yaml" "$root/local/server/nginx.conf" "$stage/local/server/"
  cp "$root/local/server/.env" "$stage/local/server/.env"
  { echo "KC_ADMIN=$KC_ADMIN"; echo "KC_ADMIN_PASSWORD=$KC_ADMIN_PASSWORD"; } >> "$stage/local/server/.env"
  render_realm > "$stage/local/server/import/realm-pfa.json"
  cp "$root/secrets/ca/lab-ca.crt" "$root/secrets/ca/lab-server.fullchain.crt" \
     "$root/secrets/ca/lab-server.key" "$stage/local/server/ca/"
  cat > "$stage/local/server/oauth2-rh.env" <<EOF
OAUTH2_PROXY_PROVIDER=oidc
OAUTH2_PROXY_OIDC_ISSUER_URL=https://sso.pfa.lab/realms/pfa
OAUTH2_PROXY_CLIENT_ID=rh-local
OAUTH2_PROXY_CLIENT_SECRET=$RH_CLIENT_SECRET
OAUTH2_PROXY_COOKIE_SECRET=$RH_COOKIE_SECRET
OAUTH2_PROXY_REDIRECT_URL=https://rh.pfa.lab/oauth2/callback
OAUTH2_PROXY_UPSTREAMS=http://app:8000
OAUTH2_PROXY_HTTP_ADDRESS=0.0.0.0:4180
OAUTH2_PROXY_REVERSE_PROXY=true
OAUTH2_PROXY_EMAIL_DOMAINS=*
OAUTH2_PROXY_SCOPE=openid email profile
OAUTH2_PROXY_CODE_CHALLENGE_METHOD=S256
OAUTH2_PROXY_COOKIE_SECURE=true
OAUTH2_PROXY_COOKIE_CSRF_PER_REQUEST=true
OAUTH2_PROXY_SKIP_PROVIDER_BUTTON=true
OAUTH2_PROXY_SET_XAUTHREQUEST=true
OAUTH2_PROXY_PASS_USER_HEADERS=true
OAUTH2_PROXY_PROVIDER_CA_FILES=/etc/ssl/lab-ca.crt
OAUTH2_PROXY_ALLOWED_GROUPS=employee,finance,admin
OAUTH2_PROXY_WHITELIST_DOMAINS=sso.pfa.lab,rh.pfa.lab
EOF
  echo "pushing the AFTER stack to the server VM..."
  tar -C "$stage" -cf - . | ssh_server 'rm -rf pfa-after && mkdir pfa-after && tar -xf - -C pfa-after'
  # Free RAM and the DB port: only one app stack runs at a time on this VM.
  ssh_server 'ids=$(sudo docker ps -q); [ -z "$ids" ] || sudo docker stop $ids >/dev/null'
  ssh_server 'sudo mkdir -p /var/log/keycloak && sudo chown 1000:1000 /var/log/keycloak'
  ssh_server 'cd pfa-after/local/server && sudo docker compose -f compose.after.yaml up -d --build 2>&1 | tail -4'
  echo "server stack starting. Keycloak imports the realm on first boot (~1 min)."
}

deploy_wazuh() {
  echo "installing Keycloak decoder and rules on the Wazuh manager..."
  ssh_wazuh 'sudo tee /var/ossec/etc/decoders/keycloak-decoders.xml >/dev/null' < "$root/local/wazuh/keycloak-decoders.xml"
  ssh_wazuh 'sudo tee /var/ossec/etc/rules/keycloak-rules.xml >/dev/null'       < "$root/local/wazuh/keycloak-rules.xml"
  ssh_wazuh 'sudo chown wazuh:wazuh /var/ossec/etc/decoders/keycloak-decoders.xml /var/ossec/etc/rules/keycloak-rules.xml'
  ssh_wazuh 'sudo systemctl restart wazuh-manager'
  echo "pointing the server agent at the Keycloak log..."
  ssh_server 'sudo python3 - <<"PY"
import re
p="/var/ossec/etc/ossec.conf"; s=open(p).read()
s=re.sub(r"\s*<localfile>\s*<log_format>syslog</log_format>\s*<location>/var/log/keycloak/keycloak\.log</location>\s*</localfile>","",s)
s=s.rstrip()+"\n\n<ossec_config>\n  <localfile>\n    <log_format>syslog</log_format>\n    <location>/var/log/keycloak/keycloak.log</location>\n  </localfile>\n</ossec_config>\n"
open(p,"w").write(s)
PY'
  ssh_server 'sudo systemctl restart wazuh-agent'
  echo "Wazuh now receives Keycloak login events."
}

install_client_ca() {
  [ -f "$root/secrets/ca/lab-ca.crt" ] || bash "$root/local/ca/make-ca.sh"
  echo "installing the lab CA in the client's system trust store..."
  cat "$root/secrets/ca/lab-ca.crt" | ssh_client 'sudo tee /usr/local/share/ca-certificates/pfa-lab.crt >/dev/null && sudo update-ca-certificates 2>&1 | tail -1'
  echo "Note: if the client's browser keeps its own store (Firefox), import secrets/ca/lab-ca.crt there too."
}

deploy_cloud_app() {
  require_secrets
  echo "redeploying the cloud app in AFTER form (Portail Finance)..."
  tar -cf - --exclude=__pycache__ app cloud/app \
    | bash "$root/local/scripts/cloud-ssh.sh" app 'cloud-init status --wait >/dev/null 2>&1; rm -rf pfa-after && mkdir pfa-after && tar -xf - -C pfa-after'
  bash "$root/local/scripts/cloud-ssh.sh" app 'command -v docker >/dev/null || { sudo apt-get update -qq && sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -qq docker.io docker-compose docker-buildx >/dev/null; }'
  bash "$root/local/scripts/cloud-ssh.sh" app 'cd pfa-after/cloud/app && ids=$(sudo docker ps -q); [ -z "$ids" ] || sudo docker stop $ids >/dev/null; sudo docker compose -f compose.after.yaml up -d --build 2>&1 | tail -4'
}

deploy_cloud_proxy() {
  require_secrets
  [ -f "$root/secrets/ca/lab-gateway.key" ] || bash "$root/local/ca/make-ca.sh"
  local stage; stage="$(mktemp -d)"; trap 'rm -rf "$stage"' RETURN
  mkdir -p "$stage/ca"
  cp "$root/cloud/gateway/compose.yaml" "$root/cloud/gateway/nginx.conf" "$stage/"
  cp "$root/secrets/ca/lab-ca.crt" "$root/secrets/ca/lab-gateway.fullchain.crt" \
     "$root/secrets/ca/lab-gateway.key" "$stage/ca/"
  cat > "$stage/oauth2-finance.env" <<EOF
OAUTH2_PROXY_PROVIDER=oidc
OAUTH2_PROXY_OIDC_ISSUER_URL=https://sso.pfa.lab/realms/pfa
OAUTH2_PROXY_CLIENT_ID=finance-cloud
OAUTH2_PROXY_CLIENT_SECRET=$FIN_CLIENT_SECRET
OAUTH2_PROXY_COOKIE_SECRET=$FIN_COOKIE_SECRET
OAUTH2_PROXY_REDIRECT_URL=https://finance.pfa.lab/oauth2/callback
OAUTH2_PROXY_UPSTREAMS=http://10.20.2.10:8000
OAUTH2_PROXY_HTTP_ADDRESS=0.0.0.0:4180
OAUTH2_PROXY_REVERSE_PROXY=true
OAUTH2_PROXY_EMAIL_DOMAINS=*
OAUTH2_PROXY_SCOPE=openid email profile
OAUTH2_PROXY_CODE_CHALLENGE_METHOD=S256
OAUTH2_PROXY_COOKIE_SECURE=true
OAUTH2_PROXY_COOKIE_CSRF_PER_REQUEST=true
OAUTH2_PROXY_SKIP_PROVIDER_BUTTON=true
OAUTH2_PROXY_SET_XAUTHREQUEST=true
OAUTH2_PROXY_PASS_USER_HEADERS=true
OAUTH2_PROXY_PROVIDER_CA_FILES=/etc/ssl/lab-ca.crt
OAUTH2_PROXY_ALLOWED_GROUPS=finance,admin
OAUTH2_PROXY_WHITELIST_DOMAINS=sso.pfa.lab,finance.pfa.lab
EOF
  echo "pushing the Finance proxy to the cloud gateway..."
  tar -C "$stage" -cf - . | bash "$root/local/scripts/cloud-ssh.sh" gateway 'rm -rf proxy && mkdir proxy && tar -xf - -C proxy'
  bash "$root/local/scripts/cloud-ssh.sh" gateway 'command -v docker >/dev/null || { sudo apt-get update -qq && sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -qq docker.io docker-compose >/dev/null; }'
  bash "$root/local/scripts/cloud-ssh.sh" gateway 'cd proxy && sudo docker compose up -d 2>&1 | tail -4'
}

case "${1:-}" in
  secrets)     gen_secrets ;;
  ca)          bash "$root/local/ca/make-ca.sh" ;;
  server)      deploy_server ;;
  wazuh)       deploy_wazuh ;;
  client)      install_client_ca ;;
  cloud-app)   deploy_cloud_app ;;
  cloud-proxy) deploy_cloud_proxy ;;
  local)       bash "$root/local/ca/make-ca.sh"; deploy_server; deploy_wazuh; install_client_ca ;;
  cloud)       deploy_cloud_app; deploy_cloud_proxy ;;
  down-after)  ssh_server 'cd pfa-after/local/server && sudo docker compose -f compose.after.yaml down 2>&1 | tail -3' ;;
  *)           sed -n 2,20p "$0"; exit 1 ;;
esac
