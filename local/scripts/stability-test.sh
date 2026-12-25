#!/usr/bin/env bash
# Usage: stability-test.sh <vm name> <ssh port>
# Loads a Docker VM for 60 s. A healthy VM takes about 60 s of real time and reports no stall.
root="$(cd "$(dirname "$0")/../.." && pwd)"
console="$root/vms/$1/console.log"; vbox="$root/vms/$1/Logs/VBox.log"
count() { echo "$(grep -cE 'self-detected stall|soft lockup' "$console") $(grep -c 'Guest seems to be unresponsive' "$vbox")"; }
before=($(count)); start=$SECONDS
timeout 170 bash "$root/local/scripts/lab-ssh.sh" "$2" 'end=$((SECONDS+60)); n=0
(while [ $SECONDS -lt $end ]; do dd if=/dev/zero of=/tmp/load bs=1M count=200 oflag=direct status=none; done) &
(while [ $SECONDS -lt $end ]; do sha256sum /tmp/load >/dev/null 2>&1; done) &
while [ $SECONDS -lt $end ]; do sudo docker run --rm --entrypoint true postgres:17-alpine && n=$((n+1)); done
wait; rm -f /tmp/load; echo "containers started: $n"'
code=$?; sleep 2; after=($(count))
echo "$1: exit=$code real_time=$((SECONDS-start))s kernel_stalls=$((after[0]-before[0])) freezes=$((after[1]-before[1]))"
