#!/usr/bin/env bash
# A1 reconnaissance: from Kali, scan the servers and admin zones. Measures hosts and open ports found.
set -eu
targets="10.10.20.0/24 10.10.30.0/24"
sudo nmap -n -T4 --top-ports 200 --open -oG - $targets 2>/dev/null | awk '
  /Host:/ { if ($0 ~ /Ports:/) hosts++ }
  { while (match($0, /[0-9]+\/open/)) { ports++; $0 = substr($0, RSTART+RLENGTH) } }
  END { print hosts+0, ports+0 }'
