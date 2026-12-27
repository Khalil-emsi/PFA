#!/usr/bin/env bash
# Usage: measure-performance.sh before|after [local|cloud]
# Measures the network and the HR application of both sites as the client sees them (about 1 minute per site).
# Adds every sample to results/performance.csv, then prints a summary.
# The tests run one after the other on purpose: at the same time, they would slow each other down.
# The speed and load of this PC's processor are recorded too, because they change the results: Windows
# usually holds the processor at 60% of its nominal speed, and the application is twice as fast when it does not.
# A run is only usable if the processor stayed in its usual state (see "usable" below).
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"; root="$here/../.."
state="${1:-}" sites="${2:-local cloud}"
[[ "$state" =~ ^(before|after)$ && "$sites" =~ ^(local|cloud|local cloud)$ ]] || { sed -n 2p "$0"; exit 1; }
csv="$root/results/performance.csv" run="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
samples="$(mktemp)" stop="$(mktemp -u)"; trap 'touch "$stop"; wait; rm -f "$samples" "$samples.pc" "$stop"' EXIT
setting() { sed -n "s/^$1=//p" "$2" | tr -d '\r'; }

# Runs on the client. Reads the user name and password from its input, prints "<measure> <value>" lines.
probe='
set -eu; read -r user; read -r password; jar="$(mktemp)"; trap "rm -f $jar" EXIT
ping -n -c 50 -i 0.2 $target | sed -n "s/.*time=\([0-9.]*\) ms/ping_ms \1/p; s/.* \([0-9.]*\)% packet loss.*/ping_loss_percent \1/p"
for i in 1 2 3; do
  for way in upload: download:-R; do
    iperf3 -c $target -t 5 -O 1 -J ${way#*:} | python3 -c "
import json, sys
print(sys.argv[1] + \"_mbps\", round(json.load(sys.stdin)[\"end\"][\"sum_received\"][\"bits_per_second\"] / 1e6, 2))" ${way%:*}
  done
done
# A page only counts if it arrived with the expected code
timed() { name=$1 code=$2; shift 2; curl -s -m 20 -o /dev/null -w "%{http_code} %{time_total}\n" "$@" | awk -v n=$name -v c=$code "\$1 != c {print n \": got \" \$1 > \"/dev/stderr\"; exit 1} {print n, \$2 * 1000}"; }
for i in $(seq 10); do timed login_ms 302 -c $jar --data-urlencode "username=$user" --data-urlencode "password=$password" http://$target/login; done
for i in $(seq 100); do timed page_ms 200 -b $jar http://$target/; done
'

for site in $sites; do
  case $site in
    local) target=10.10.20.10 env="$root/local/server/.env"; on_server() { bash "$here/lab-ssh.sh" 2210 "$@"; } ;;
    cloud) target=10.20.2.10 env="$root/cloud/app/.env"; on_server() { bash "$here/cloud-ssh.sh" app "$@"; } ;;
  esac
  echo "measuring the $site site..."
  # The speed test server stops by itself
  on_server 'command -v iperf3 >/dev/null || { echo "iperf3 is missing on $(hostname)" >&2; exit 1; }; nohup timeout 120 iperf3 -s >/dev/null 2>&1 &'
  rm -f "$stop"
  STOP_FILE="$(cygpath -w "$stop")" powershell.exe -NoProfile -Command 'while (-not (Test-Path $env:STOP_FILE)) {
    $c = (Get-Counter "\Processor Information(_Total)\% Processor Performance", "\Processor(_Total)\% Processor Time" -SampleInterval 3).CounterSamples
    [string]::Format([cultureinfo]::InvariantCulture, "pc_speed_percent {0:F0}`npc_load_percent {1:F0}", $c[0].CookedValue, $c[1].CookedValue) }' > "$samples.pc" &
  { setting APP_USER "$env"; setting APP_PASSWORD "$env"; } | bash "$here/lab-ssh.sh" 2211 "target=$target; $probe" |
    tr -d '\r' | awk -v p="$state,$run,$site" '{print p "," $1 "," $2}' >> "$samples"
  touch "$stop"; wait
  tr -d '\r' < "$samples.pc" | awk -v p="$state,$run,$site" '{print p "," $1 "," $2}' >> "$samples"; rm "$samples.pc"
  on_server 'pkill -x iperf3 || true'
done

[ -f "$csv" ] || echo "state,run,site,measure,value" > "$csv"
cat "$samples" >> "$csv"
python - "$(cygpath -m "$samples")" <<'P'
import statistics, sys
from collections import defaultdict
groups = defaultdict(list)
for line in open(sys.argv[1]):
    _, _, site, measure, value = line.strip().split(",")
    groups[site, measure].append(float(value))
print(f"{'site':6} {'measure':18} {'samples':>7} {'median':>8} {'lowest':>8} {'highest':>8}")
for (site, measure), v in groups.items():
    print(f"{site:6} {measure:18} {len(v):7} {statistics.median(v):8.1f} {min(v):8.1f} {max(v):8.1f}")
for site in dict.fromkeys(site for site, _ in groups):
    speed, load = groups[site, "pc_speed_percent"], groups[site, "pc_load_percent"]
    usable = sum(s <= 70 for s in speed) >= 0.9 * len(speed) and statistics.median(load) <= 40
    print(f"{site}: {'usable' if speed and usable else 'NOT USABLE, the processor was not in its usual state'}")
P
