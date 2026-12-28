#!/usr/bin/env bash
# Sprint 7 — re-run the LOCAL attacks (A1, A2-ssh, A2-app) in the AFTER (Zero Trust) state,
# 5 runs each, appending rows to results/after.csv in the same schema as before.csv.
# Attacks run FROM kali (10.10.10.66, USERS zone); detection is read from Wazuh by detect.sh.
# No AWS needed for these three; the cloud attacks (A3, A4, cloud A1/A2) are a separate step.
set -eu
cd "$(dirname "$0")/../.."
ROOT="$(pwd)"
KEY=secrets/lab_ed25519
KALI="ssh -i $KEY -p 2212 -o StrictHostKeyChecking=no -o LogLevel=ERROR lab@127.0.0.1"
SRCIP=10.10.10.66          # kali, the attacker
TARGET=10.10.20.10         # server
CSV=results/after.csv

[ -f "$CSV" ] || echo "state,attack,run,success,machines_or_hosts,ports_or_attempts,detected,detect_seconds,notes" > "$CSV"

# detect "<pattern>" <start_epoch>  ->  echoes: <detected yes|no> <detect_seconds|-> <collected>
detect() {
  local out; out="$(bash attacks/detect.sh "$1" "$2" 2>/dev/null)"
  local det secs coll
  if echo "$out" | grep -q '=> DETECTED'; then det=yes; else det=no; fi
  secs="$(echo "$out" | sed -n 's/.*(\([0-9]\+\)s after the start).*/\1/p' | head -1)"
  coll="$(echo "$out" | sed -n 's/^collected: *\([0-9]\+\).*/\1/p' | head -1)"
  echo "$det ${secs:--} ${coll:-0}"
}

run_a1() {
  local run="$1" start out hosts ports d
  start=$(date +%s)
  out="$($KALI 'bash -s' < attacks/a1-scan.sh 2>/dev/null)"
  hosts="$(echo "$out" | awk '{print $1}')"; ports="$(echo "$out" | awk '{print $2}')"
  sleep 8
  read -r det secs coll <<<"$(detect "$SRCIP" "$start")"
  echo "local,A1,$run,yes,${hosts:-0},${ports:-0},$det,${secs#-},collected=$coll" | tee -a "$CSV"
}

run_a2ssh() {
  local run="$1" start out succ n det secs coll
  start=$(date +%s)
  out="$($KALI "bash -s $TARGET 1" < attacks/a2-ssh-slow.sh 2>/dev/null)"
  succ="$(echo "$out" | awk '{print $1}')"; n="$(echo "$out" | awk '{print $2}')"
  sleep 5
  read -r det secs coll <<<"$(detect "$SRCIP" "$start")"
  [ "$succ" = yes ] && s=yes || s=no
  echo "local,A2-ssh,$run,$s,$TARGET,${n:-0},$det,${secs#-},collected=$coll" | tee -a "$CSV"
}

run_a2app() {
  local run="$1" start out succ n det secs coll
  start=$(date +%s)
  out="$($KALI "bash -s $TARGET 0" < attacks/a2-app.sh 2>/dev/null)"
  succ="$(echo "$out" | awk '{print $1}')"; n="$(echo "$out" | awk '{print $2}')"
  sleep 5
  read -r det secs coll <<<"$(detect "$SRCIP" "$start")"
  [ "$succ" = yes ] && s=yes || s=no
  echo "local,A2-app,$run,$s,$TARGET,${n:-0},$det,${secs#-},collected=$coll" | tee -a "$CSV"
}

echo "### A1 scan x5"
for r in 1 2 3 4 5; do run_a1 "$r"; done
echo "### A2-ssh x5"
for r in 1 2 3 4 5; do run_a2ssh "$r"; done
echo "### A2-app x5"
for r in 1 2 3 4 5; do run_a2app "$r"; done
echo "DONE local AFTER campaign."
