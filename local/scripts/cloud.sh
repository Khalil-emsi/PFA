#!/usr/bin/env bash
# Usage: cloud.sh plan|up|deploy|agents|down|status
#   plan:   show what would be created, without creating anything
#   up:     create the cloud site (uses AWS credits until "down")
#   deploy: install the application, once local/pfsense/apply.sh has connected the tunnel
#   agents: install the Wazuh agent on both servers, once the lab is running
#   down:   delete the whole cloud site; the budget alert stays
#   status: list what currently exists
set -euo pipefail
root="$(cd "$(dirname "$0")/../.." && pwd)"
tf="$root/tools/terraform/terraform.exe"
profile=aws-toolkit

key() { # WireGuard key pair, created once and kept in secrets/
  local file="$root/secrets/wg-$1"
  if [ ! -f "$file.key" ]; then
    openssl genpkey -algorithm X25519 -outform DER -out "$file.der"
    openssl pkey -inform DER -in "$file.der" -outform DER | tail -c 32 | base64 > "$file.key"
    openssl pkey -inform DER -in "$file.der" -pubout -outform DER | tail -c 32 | base64 > "$file.pub"
    rm "$file.der"
  fi
}
key gateway; key pfsense
export TF_VAR_gateway_private_key="$(tr -d '\r\n' < "$root/secrets/wg-gateway.key")"
export TF_VAR_pfsense_public_key="$(tr -d '\r\n' < "$root/secrets/wg-pfsense.pub")"
export TF_VAR_ssh_public_key="$(tr -d '\r\n' < "$root/secrets/lab_ed25519.pub")"
mkdir -p "$root/tools/terraform-plugins"
export TF_PLUGIN_CACHE_DIR="X:/PFA/tools/terraform-plugins"

aws sts get-caller-identity --profile $profile >/dev/null 2>&1 || { echo "Not signed in. Run: aws login --profile $profile"; exit 1; }
cd "$root/terraform/site"
[ -d .terraform ] || "$tf" init -input=false -no-color >/dev/null

case "${1:-}" in
  plan) "$tf" plan -input=false -no-color ;;
  up)   rm -f "$root/secrets/known_hosts_cloud"; "$tf" apply -input=false -no-color ${2:+"$2"} ;;
  down) rm -f "$root/secrets/known_hosts_cloud"; "$tf" destroy -input=false -no-color ${2:+"$2"} ;;
  deploy)
    cd "$root"
    tar -cf - --exclude=__pycache__ app cloud/app local/server/setup.sh | bash local/scripts/cloud-ssh.sh app 'cloud-init status --wait >/dev/null; mkdir -p pfa && tar -xf - -C pfa'
    bash local/scripts/cloud-ssh.sh app 'sudo bash pfa/local/server/setup.sh "$PWD/pfa/cloud/app" 2>&1 | tail -5' ;;
  agents)
    cd "$root"
    # A rebuilt server is a new machine with an old name: Wazuh refuses it until the old one is removed
    bash local/scripts/lab-ssh.sh 2213 'for name in pfa-gateway pfa-app; do
      id="$(sudo /var/ossec/bin/agent_control -l | grep "Name: $name," | grep -v "Active" | grep -oP "ID: \K[0-9]+" || true)"
      [ -z "$id" ] || sudo /var/ossec/bin/manage_agents -r "$id" >/dev/null
    done'
    pids=()
    for server in gateway app; do
      bash local/scripts/cloud-ssh.sh $server 'cat > agent.sh; echo "$(hostname): $(sudo bash agent.sh)"' < local/wazuh/agent.sh & pids+=($!)
    done
    for pid in "${pids[@]}"; do wait "$pid"; done ;;
  status)
    "$tf" state list 2>/dev/null | grep -v '^data' || echo "nothing exists in the cloud"
    aws ec2 describe-instances --profile $profile --region eu-north-1 --filters Name=tag:Project,Values=pfa-zero-trust \
      --query 'Reservations[].Instances[].[Tags[?Key==`Name`]|[0].Value,InstanceType,State.Name]' --output text ;;
  *) sed -n 2,8p "$0"; exit 1 ;;
esac
