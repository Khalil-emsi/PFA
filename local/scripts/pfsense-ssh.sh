#!/usr/bin/env bash
# Usage: pfsense-ssh.sh <command>
root="$(cd "$(dirname "$0")/../.." && pwd)"
exec ssh -i "$root/secrets/lab_ed25519" -p 2200 -o UserKnownHostsFile="$root/secrets/known_hosts" \
  -o StrictHostKeyChecking=accept-new -o ConnectTimeout=5 -o BatchMode=yes -o LogLevel=ERROR root@127.0.0.1 "$@"
