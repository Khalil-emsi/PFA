#!/usr/bin/env bash
# Checks that Wazuh receives the events of the lab, including the cloud site when it exists. Every line must say ok.
here="$(cd "$(dirname "$0")" && pwd)"; failed=0
on() { local port=$1; shift; timeout 30 bash "$here/lab-ssh.sh" "$port" "$@" 2>/dev/null; }
cloud() { timeout 40 bash "$here/cloud-ssh.sh" "$@" 2>/dev/null; }
check() { if [ "$2" = "$3" ]; then echo "ok    $1"; else echo "FAIL  $1: expected '$2', got '$3'"; failed=1; fi; }
SERVER=2210 CLIENT=2211 KALI=2212 WAZUH=2213
root="$here/../.."
"$root/tools/terraform/terraform.exe" -chdir="$(cygpath -m "$root")/terraform/site" output -raw gateway_public_ip 2>/dev/null | grep -qE '^[0-9.]+$' && has_cloud=1 || has_cloud=
logs=/var/ossec/logs
id="check$RANDOM$RANDOM"
port=$((20000 + RANDOM % 20000))

check "Wazuh services"             "active" "$(on $WAZUH 'systemctl is-active wazuh-manager wazuh-indexer wazuh-dashboard filebeat | sort -u')"
agents="$(on $WAZUH 'sudo /var/ossec/bin/agent_control -l' | tr -d '\r')"
for name in pfa-server ${has_cloud:+pfa-gateway pfa-app}; do
  check "agent on $name" "Active" "$(sed -n "s/.*Name: $name, IP: any, //p" <<< "$agents")"
done

# One event of each kind, recognisable by its random name or port
on $CLIENT "curl -s -m 8 -o /dev/null -d 'username=local$id&password=x' http://10.10.20.10/login"
on $KALI "ssh -o BatchMode=yes -o StrictHostKeyChecking=no -o ConnectTimeout=5 local$id@10.10.20.10 true"
if [ $has_cloud ]; then
  on $CLIENT "curl -s -m 8 -o /dev/null -d 'username=cloud$id&password=x' http://10.20.2.10/login"
  on $KALI "ssh -o BatchMode=yes -o StrictHostKeyChecking=no -o ConnectTimeout=5 cloud$id@10.20.2.10 true"
fi
on $KALI "timeout 2 bash -c 'exec 3<>/dev/tcp/192.168.1.254/$port'"
found() { on $WAZUH "for i in \$(seq 12); do sudo grep -q $1 $logs/$2 && { echo yes; exit; }; sleep 2; done; echo no"; }
check "failed app login collected"   "yes" "$(found "login_failed.*local$id" archives/archives.json)"
check "firewall block collected"     "yes" "$(found "block,in.*192.168.1.254.*$port" archives/archives.json)"
check "failed SSH login raises an alert" "yes" "$(found "local$id" alerts/alerts.json)"
if [ $has_cloud ]; then
  check "failed cloud app login collected" "yes" "$(found "login_failed.*cloud$id" archives/archives.json)"
  check "failed cloud SSH login raises an alert" "yes" "$(found "cloud$id" alerts/alerts.json)"
fi

# Detection times compare clocks of different machines
clock='chronyc tracking 2>/dev/null | grep -q Normal && echo yes || timedatectl show -p NTPSynchronized --value'
check "local Linux clocks synchronised" "yes" "$(for p in $SERVER $CLIENT $KALI $WAZUH; do on $p "$clock" || echo unreachable; done | sort -u | tr -d '\r')"
[ -z $has_cloud ] || check "cloud clocks synchronised" "yes" "$(for s in gateway app; do cloud $s "$clock" || echo unreachable; done | sort -u | tr -d '\r')"
check "pfSense clock synchronised"   "yes" "$(timeout 20 bash "$here/pfsense-ssh.sh" "ntpq -pn | grep -q '^\*' && echo yes || echo no" 2>/dev/null)"
exit $failed
