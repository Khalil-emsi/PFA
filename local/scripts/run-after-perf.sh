#!/usr/bin/env bash
# Sprint 7 — AFTER performance, measured from the client (10.10.10.10), appended to results/performance.csv
# as state=after. Mirrors measure-performance.sh's NETWORK probe exactly (so ping/throughput are directly
# comparable to BEFORE), records PC speed/load for the usable gate, and adds the AFTER-only SSO access
# latency (time to the 302 from the protected endpoint), since the app now sits behind HTTPS/SSO and the
# old http://…/login probe is deliberately blocked. Run from x:\PFA.
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"; root="$here/../.."
csv="$root/results/performance.csv"; run="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
samples="$(mktemp)"; stop="$(mktemp -u)"
trap 'touch "$stop" 2>/dev/null; rm -f "$samples" "$samples.pc"; rm -f "$stop"' EXIT
CLIENT=2211

probe='
set -u; target=$1; sso=$2
ping -n -c 50 -i 0.2 $target | sed -n "s/.*time=\([0-9.]*\) ms/ping_ms \1/p; s/.* \([0-9.]*\)% packet loss.*/ping_loss_percent \1/p"
for i in 1 2 3; do
  for way in upload: download:-R; do
    iperf3 -c $target -t 5 -O 1 -J ${way#*:} 2>/dev/null | python3 -c "
import json,sys
try: print(sys.argv[1]+\"_mbps\", round(json.load(sys.stdin)[\"end\"][\"sum_received\"][\"bits_per_second\"]/1e6,2))
except Exception: pass" ${way%:*} || true
  done
done
# AFTER-only: time the protected endpoint (302 redirect to SSO) 10x — the Zero-Trust access first hop
for i in $(seq 10); do
  curl -sk -o /dev/null -w "sso_302_ms %{time_total}\n" -m 15 "$sso" | awk "{print \$1, \$2*1000}"
done
'

for site in local cloud; do
  case $site in
    local) target=10.10.20.10 sso="https://rh.pfa.lab/"      ; on_server() { bash "$here/lab-ssh.sh" 2210 "$@"; } ;;
    cloud) target=10.20.2.10  sso="https://finance.pfa.lab/" ; on_server() { bash "$here/cloud-ssh.sh" app "$@"; } ;;
  esac
  echo "measuring the $site site (after)..."
  on_server 'command -v iperf3 >/dev/null || { echo "iperf3 missing on $(hostname)" >&2; exit 1; }; nohup timeout 120 iperf3 -s >/dev/null 2>&1 &'
  rm -f "$stop"
  STOP_FILE="$(cygpath -w "$stop")" powershell.exe -NoProfile -Command 'while (-not (Test-Path $env:STOP_FILE)) {
    $c = (Get-Counter "\Processor Information(_Total)\% Processor Performance", "\Processor(_Total)\% Processor Time" -SampleInterval 3).CounterSamples
    [string]::Format([cultureinfo]::InvariantCulture, "pc_speed_percent {0:F0}`npc_load_percent {1:F0}", $c[0].CookedValue, $c[1].CookedValue) }' > "$samples.pc" &
  pcpid=$!
  bash "$here/lab-ssh.sh" $CLIENT "bash -s $target $sso" <<<"$probe" \
    | tr -d '\r' | awk -v p="after,$run,$site" '$1 && $2 {print p "," $1 "," $2}' >> "$samples"
  touch "$stop"; wait "$pcpid" 2>/dev/null || true
  tr -d '\r' < "$samples.pc" | awk -v p="after,$run,$site" '$1 && $2 {print p "," $1 "," $2}' >> "$samples"; rm -f "$samples.pc"
  on_server 'pkill -x iperf3 || true'
done

cat "$samples" >> "$csv"
python "$(cygpath -m "$here")/perf-summary.py" "$(cygpath -m "$samples")" after 2>/dev/null || \
python - "$(cygpath -m "$samples")" <<'P'
import statistics,sys
from collections import defaultdict
g=defaultdict(list)
for line in open(sys.argv[1]):
    _,_,site,measure,value=line.strip().split(","); g[site,measure].append(float(value))
print(f"{'site':6} {'measure':18} {'n':>4} {'median':>8} {'min':>8} {'max':>8}")
for (site,measure),v in sorted(g.items()):
    print(f"{site:6} {measure:18} {len(v):4} {statistics.median(v):8.1f} {min(v):8.1f} {max(v):8.1f}")
for site in dict.fromkeys(s for s,_ in g):
    sp=g.get((site,'pc_speed_percent'),[]); ld=g.get((site,'pc_load_percent'),[])
    usable = sp and sum(s<=70 for s in sp)>=0.9*len(sp) and statistics.median(ld)<=40
    print(f"{site}: {'USABLE' if usable else 'NOT USABLE (processor not in usual state)'}")
P
echo "appended AFTER samples to results/performance.csv (run $run)"
