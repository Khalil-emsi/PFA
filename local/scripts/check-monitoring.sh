#!/usr/bin/env bash
# Checks that Wazuh receives the events of the local site. Every line must say ok.
here="$(cd "$(dirname "$0")" && pwd)"; failed=0
on() { local port=$1; shift; timeout 30 bash "$here/lab-ssh.sh" "$port" "$@" 2>/dev/null; }
check() { if [ "$2" = "$3" ]; then echo "ok    $1"; else echo "FAIL  $1: expected '$2', got '$3'"; failed=1; fi; }
SERVER=2210 CLIENT=2211 KALI=2212 WAZUH=2213
logs=/var/ossec/logs
id="check$RANDOM$RANDOM"
port=$((20000 + RANDOM % 20000))

check "Wazuh services"             "active" "$(on $WAZUH 'systemctl is-active wazuh-manager wazuh-indexer wazuh-dashboard filebeat | sort -u')"
check "agent on the server"        "Active" "$(on $WAZUH 'sudo /var/ossec/bin/agent_control -l' | sed -n 's/.*pfa-server, IP: any, //p' | tr -d '\r')"

# One event of each kind, recognisable by its random name or port
on $CLIENT "curl -s -m 8 -o /dev/null -d 'username=$id&password=x' http://10.10.20.10/login"
on $KALI "ssh -o BatchMode=yes -o StrictHostKeyChecking=no -o ConnectTimeout=5 $id@10.10.20.10 true"
on $KALI "timeout 2 bash -c 'exec 3<>/dev/tcp/192.168.1.254/$port'"
found() { on $WAZUH "for i in \$(seq 12); do sudo grep -q $1 $logs/$2 && { echo yes; exit; }; sleep 2; done; echo no"; }
check "failed app login collected"   "yes" "$(found "login_failed.*$id" archives/archives.json)"
check "firewall block collected"     "yes" "$(found "block,in.*192.168.1.254.*$port" archives/archives.json)"
check "failed SSH login raises an alert" "yes" "$(found "$id" alerts/alerts.json)"

# Detection times compare clocks of different machines
spread="$(for p in $SERVER $CLIENT $KALI $WAZUH; do on $p "chronyc tracking 2>/dev/null | grep -q Normal || timedatectl show -p NTPSynchronized --value"; done | sort -u | tr -d '\r')"
check "Linux clocks synchronised"    "yes" "$spread"
check "pfSense clock synchronised"   "yes" "$(timeout 20 bash "$here/pfsense-ssh.sh" "ntpq -pn | grep -q '^\*' && echo yes || echo no" 2>/dev/null)"
exit $failed
