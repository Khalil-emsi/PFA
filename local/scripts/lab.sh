#!/usr/bin/env bash
# Usage: lab.sh start|stop|status|setup-mode <vm>|lab-mode <vm>
#   lab-mode:   the VM's only network is its zone, behind pfSense (normal state)
#   setup-mode: direct internet access and SSH through VirtualBox, to install software without pfSense
set -euo pipefail
here="$(dirname "$0")"; vb="/c/Program Files/Oracle/VirtualBox/VBoxManage.exe"
declare -A ports=([pfa-server]=2210 [pfa-client]=2211 [pfa-kali]=2212 [pfa-wazuh]=2213)
running() { "$vb" list runningvms | grep -q "^\"$1\""; }
exists() { "$vb" list vms | grep -q "^\"$1\""; }
start() { running "$1" || "$vb" startvm "$1" --type headless | tail -1; }
answers() { timeout 8 bash "$here/lab-ssh.sh" "$1" true 2>/dev/null; }

case "${1:-}" in
  start)
    start pfa-pfsense
    until timeout 5 bash -c 'exec 3<>/dev/tcp/127.0.0.1/2200 && head -c 4 <&3' 2>/dev/null | grep -q SSH; do sleep 3; done
    echo "pfSense is up"
    for vm in "${!ports[@]}"; do if exists "$vm"; then start "$vm"; fi; done ;;
  stop)
    for vm in "${!ports[@]}" pfa-pfsense; do
      if exists "$vm" && running "$vm"; then "$vb" controlvm "$vm" acpipowerbutton 2>/dev/null; [ "$vm" = pfa-pfsense ] || sleep 1; fi
    done
    for _ in $(seq 45); do "$vb" list runningvms | grep -q '"pfa-' || { echo "all stopped"; exit 0; }; sleep 2; done
    echo "still running:"; "$vb" list runningvms | grep '"pfa-'; exit 1 ;;
  status)
    "$vb" list runningvms | grep '"pfa-' || echo "nothing running"
    for vm in "${!ports[@]}"; do if exists "$vm" && running "$vm"; then answers "${ports[$vm]}" && echo "$vm: SSH ok" || echo "$vm: no SSH"; fi; done ;;
  lab-mode|setup-mode)
    vm="$2"; port="${ports[$vm]}"
    running "$vm" && { echo "stop $vm first"; exit 1; }
    "$vb" modifyvm "$vm" --natpf1 delete ssh 2>/dev/null || true
    if [ "$1" = lab-mode ]; then "$vb" modifyvm "$vm" --cableconnected1 off
    else "$vb" modifyvm "$vm" --cableconnected1 on --natpf1 "ssh,tcp,127.0.0.1,$port,,22"; fi
    echo "$vm: $1" ;;
  *) sed -n 2,4p "$0"; exit 1 ;;
esac
