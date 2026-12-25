#!/usr/bin/env bash
# Usage: cloud-ssh.sh app|gateway <command>     (through pfSense and the tunnel: AWS exposes no SSH port)
root="$(cd "$(dirname "$0")/../.." && pwd)"
case "$1" in app) host=10.20.2.10;; gateway) host=10.99.0.1;; *) sed -n 2p "$0"; exit 1;; esac; shift
# Servers get new identities at each rebuild; cloud.sh clears this file when that happens
exec ssh -i "$root/secrets/lab_ed25519" -o UserKnownHostsFile="$root/secrets/known_hosts_cloud" \
  -o StrictHostKeyChecking=accept-new -o ConnectTimeout=15 -o BatchMode=yes -o LogLevel=ERROR \
  -o ProxyCommand="bash '$root/local/scripts/pfsense-ssh.sh' nc %h %p" "lab@$host" "$@"
