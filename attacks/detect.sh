#!/usr/bin/env bash
# Measurement helper (not an attack). Reports whether Wazuh saw an attack and when.
# Usage: detect.sh "<text to search>" [since_epoch]
#   <text>:       something the attack leaves in the logs (a source IP, a user name, a port)
#   since_epoch:  only count events at or after this time (date +%s). Default: last 10 minutes.
# Lines mentioning /var/ossec/logs/ are skipped: they are this helper's own commands, which the
# Wazuh server logs about itself as "sudo to ROOT" and which would otherwise look like detections.
here="$(cd "$(dirname "$0")" && pwd)"
pattern="${1:?need a search string}"; since="${2:-$(( $(date +%s) - 600 ))}"
since_iso="$(date -u -d "@$since" +%Y-%m-%dT%H:%M:%S)"
scan() { bash "$here/../local/scripts/lab-ssh.sh" 2213 "sudo awk -v p='$pattern' -v s='$since_iso' '
    index(\$0,\"/var/ossec/logs/\"){ next }
    index(\$0,p){ i=index(\$0,\"\\\"timestamp\\\":\\\"\"); ts=substr(\$0,i+13,19);
      if(i>0 && ts>=s){ c++; if(f==\"\")f=ts } }
    END{ printf \"%d|%s\", c+0, f }' /var/ossec/logs/$1 2>/dev/null"; }
IFS='|' read -r acount afirst < <(scan alerts/alerts.json)
IFS='|' read -r ccount cfirst < <(scan archives/archives.json)
secs=""; [ -n "$afirst" ] && secs=$(( $(date -u -d "$afirst" +%s) - since ))
echo "search:    $pattern   (since $since_iso UTC)"
echo "alerts:    ${acount:-0}${afirst:+   first at $afirst UTC   (${secs}s after the start)}"
echo "collected: ${ccount:-0}${cfirst:+   first at $cfirst UTC}"
if [ "${acount:-0}" -gt 0 ]; then echo "=> DETECTED (alert raised)"
elif [ "${ccount:-0}" -gt 0 ]; then echo "=> collected but NOT alerted"
else echo "=> nothing recorded"; fi
