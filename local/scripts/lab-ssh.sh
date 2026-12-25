#!/usr/bin/env bash
# Usage: lab-ssh.sh <local port> <command...>
root="$(cd "$(dirname "$0")/../.." && pwd)"
port="$1"; shift
exec ssh -i "$root/secrets/lab_ed25519" -p "$port" -o UserKnownHostsFile="$root/secrets/known_hosts" \
  -o StrictHostKeyChecking=accept-new -o ConnectTimeout=5 -o BatchMode=yes -o LogLevel=ERROR lab@127.0.0.1 "$@"
