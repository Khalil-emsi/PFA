#!/usr/bin/env bash
# Reach the private cloud app 10.20.2.10 by jumping through the gateway bastion 10.99.0.1
# (reached itself through pfSense). This is the Zero-Trust path: no direct route from the
# local site to the private subnet. Usage: appjump.sh <command...>
root="$(cd "$(dirname "$0")/../.." && pwd)"
key="$root/secrets/lab_ed25519"
kh="$root/secrets/known_hosts_cloud"
common="-i $key -o UserKnownHostsFile=$kh -o StrictHostKeyChecking=accept-new -o BatchMode=yes -o LogLevel=ERROR"
gw_proxy="ssh $common -o ConnectTimeout=15 -o ProxyCommand=\"bash '$root/local/scripts/pfsense-ssh.sh' nc 10.99.0.1 22\" -W %h:%p lab@10.99.0.1"
exec ssh $common -o ConnectTimeout=20 -o ProxyCommand="$gw_proxy" "lab@10.20.2.10" "$@"
