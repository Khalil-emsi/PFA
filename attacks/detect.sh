#!/usr/bin/env bash
# Measurement helper (not an attack). Reports whether Wazuh saw an attack and when.
# Usage: detect.sh "<text to search>" [since_epoch]
#   <text>:       something unique the attack leaves in the logs (a user name, a source IP, a port)
#   since_epoch:  only count events at or after this time (date +%s). Default: last 10 minutes.
# Prints: how many alerts matched, the first alert's time, and how many archived (collected) events matched.
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
pattern="${1:?need a search string}"; since="${2:-$(( $(date +%s) - 600 ))}"
logs=/var/ossec/logs
scan() { # file -> "count|first ISO timestamp|first epoch"
  bash "$here/../local/scripts/lab-ssh.sh" 2213 "sudo awk -v p='$pattern' -v s=$since '
    index(\$0,p){
      t=\$0; sub(/.*\"timestamp\":\"/,\"\",t); sub(/\".*/,\"\",t);
      cmd=\"date -d \\\"\" t \"\\\" +%s\"; cmd|getline e; close(cmd);
      if(e>=s){c++; if(!f){f=t; fe=e}}
    }
    END{printf \"%d|%s|%s\", c, f, fe}' $logs/$1 2>/dev/null"
}
IFS='|' read -r acount afirst aepoch < <(scan alerts/alerts.json)
IFS='|' read -r ccount cfirst cepoch < <(scan archives/archives.json)
echo "search:    $pattern   (since $(date -d "@$since" '+%T'))"
echo "alerts:    $acount${afirst:+   first at $afirst   (= $(( aepoch - since )) s after the start time)}"
echo "collected: $ccount${cfirst:+   first at $cfirst}"
[ "$acount" -gt 0 ] && echo "=> DETECTED (raised an alert)" || { [ "$ccount" -gt 0 ] && echo "=> collected but NOT alerted" || echo "=> nothing recorded"; }
