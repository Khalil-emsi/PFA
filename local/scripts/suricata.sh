#!/usr/bin/env bash
# Sprint 6 — lean standalone Suricata IDS on the USERS interface (em1), where
# Kali attacks from. pfSense here is 1 vCPU / ~1.4 GB RAM, so the pfSense GUI
# package with the full ET Open ruleset is too heavy and would distort the
# AFTER performance baseline. Instead we run Suricata directly in IDS (alert)
# mode with a tiny curated ruleset for the four lab attacks, logging eve.json.
#
# "Blocking" is then achieved the Zero-Trust way: the network sensor drives
# enforcement. forward_eve tails the alerts and ships a compact line per alert
# to the Wazuh manager (10.10.30.10:514, already receiving pfSense syslog); a
# custom Wazuh decoder + rule turns an A1 scan alert into a firewall-drop
# active response (see local/wazuh/suricata-*.xml and detection.sh).
#
# Subcommands: deploy | start | stop | status | forward-on | forward-off
set -euo pipefail
root="$(cd "$(dirname "$0")/../.." && pwd)"
PF() { ssh -i "$root/secrets/lab_ed25519" -o StrictHostKeyChecking=no \
          -o UserKnownHostsFile=/dev/null -p 2200 root@127.0.0.1 "$@" \
          2>&1 | grep -v "Permanently added"; }

IF=em1
WAZUH=10.10.30.10
LOGDIR=/var/log/suricata/lab
YAML=/usr/local/etc/suricata/lab.yaml
RULES=/usr/local/etc/suricata/lab/lab.rules

cmd="${1:-deploy}"
case "$cmd" in
deploy)
  PF "sh -s" <<EOF
set -e
mkdir -p /usr/local/etc/suricata/lab $LOGDIR
cat > $RULES <<'RULES'
# Sprint 6 — curated IDS rules for the four lab attacks, seen on USERS/em1.
alert icmp any any -> any any (msg:"LAB-A1 ICMP sweep (ping scan)"; itype:8; threshold:type both, track by_src, count 10, seconds 10; classtype:attempted-recon; sid:9000001; rev:1;)
alert tcp any any -> any any (msg:"LAB-A1 TCP port scan (many SYN from one source)"; flow:to_server; flags:S,12; threshold:type both, track by_src, count 20, seconds 10; classtype:attempted-recon; sid:9000002; rev:1;)
alert tcp any any -> any 22 (msg:"LAB-A3 repeated SSH attempts (lateral/brute)"; flow:to_server; flags:S,12; threshold:type both, track by_src, count 5, seconds 60; classtype:attempted-admin; sid:9000003; rev:1;)
alert tcp any any -> any 5432 (msg:"LAB-A4 PostgreSQL connection (possible exfiltration)"; flow:to_server; flags:S,12; classtype:policy-violation; sid:9000004; rev:1;)
RULES
# lab.yaml from the stock config, overriding only HOME_NET, rule path and rule file
cp -f /usr/local/etc/suricata/suricata.yaml $YAML
sed -i '' 's#^    HOME_NET: .*#    HOME_NET: "[10.10.0.0/16,10.20.0.0/16,10.99.0.0/30]"#' $YAML
sed -i '' 's#^default-rule-path: .*#default-rule-path: /usr/local/etc/suricata/lab#' $YAML
sed -i '' 's#^  - suricata.rules#  - lab.rules#' $YAML
echo "validating..."
suricata -T -c $YAML -l $LOGDIR 2>&1 | tail -4
EOF
  ;;
start)
  PF "sh -s" <<EOF
set -e
if [ -f /var/run/suricata-lab.pid ] && kill -0 \$(cat /var/run/suricata-lab.pid) 2>/dev/null; then
  echo "already running (pid \$(cat /var/run/suricata-lab.pid))"; exit 0
fi
suricata -D -c $YAML -i $IF -l $LOGDIR --pidfile /var/run/suricata-lab.pid
sleep 3
echo "started pid \$(cat /var/run/suricata-lab.pid 2>/dev/null)"
tail -2 $LOGDIR/suricata.log 2>/dev/null || true
EOF
  ;;
stop)
  PF "pid=\$(cat /var/run/suricata-lab.pid 2>/dev/null); [ -n \"\$pid\" ] && kill \$pid 2>/dev/null; pkill -f 'suricata.*lab.yaml' 2>/dev/null; rm -f /var/run/suricata-lab.pid; echo stopped"
  # also stop the forwarder
  PF "pkill -f 'suricata-eve-forward' 2>/dev/null; rm -f /var/run/suricata-eve-forward.pid; true"
  ;;
status)
  PF "echo '--- process ---'; ps aux | grep -E 'suricata.*lab.yaml|suricata-eve-forward' | grep -v grep || echo 'not running'; echo '--- eve.json tail ---'; tail -3 $LOGDIR/eve.json 2>/dev/null || echo 'no eve.json yet'; echo '--- alert count ---'; grep -c '\"event_type\":\"alert\"' $LOGDIR/eve.json 2>/dev/null || echo 0"
  ;;
forward-on)
  # tail eve.json; for each alert ship a compact line to Wazuh syslog:
  #   suricata-lab: sid=<id> src=<ip> dst=<ip> msg="<signature>"
  PF "sh -s" <<EOF
set -e
cat > /usr/local/bin/suricata-eve-forward <<'FWD'
#!/bin/sh
LOG=$LOGDIR/eve.json
W=$WAZUH
[ -f "\$LOG" ] || : > "\$LOG"
tail -n0 -F "\$LOG" | while IFS= read -r line; do
  echo "\$line" | grep -q '"event_type":"alert"' || continue
  sid=\$(echo "\$line" | sed -n 's/.*"signature_id":\([0-9]*\).*/\1/p')
  src=\$(echo "\$line" | sed -n 's/.*"src_ip":"\([^"]*\)".*/\1/p')
  dst=\$(echo "\$line" | sed -n 's/.*"dest_ip":"\([^"]*\)".*/\1/p')
  msg=\$(echo "\$line" | sed -n 's/.*"signature":"\([^"]*\)".*/\1/p')
  logger -h "\$W" -P 514 -t suricata-lab "sid=\$sid src=\$src dst=\$dst msg=\"\$msg\""
done
FWD
chmod +x /usr/local/bin/suricata-eve-forward
if [ -f /var/run/suricata-eve-forward.pid ] && kill -0 \$(cat /var/run/suricata-eve-forward.pid) 2>/dev/null; then
  echo "forwarder already running"; exit 0
fi
nohup /usr/local/bin/suricata-eve-forward >/dev/null 2>&1 &
echo \$! > /var/run/suricata-eve-forward.pid
echo "forwarder started pid \$(cat /var/run/suricata-eve-forward.pid)"
EOF
  ;;
forward-off)
  PF "pkill -f 'suricata-eve-forward' 2>/dev/null; rm -f /var/run/suricata-eve-forward.pid; echo 'forwarder stopped'"
  ;;
persist)
  # register boot shellcmds so the IDS + forwarder come back after a reboot
  # (apply.sh reboots pfSense). Idempotent.
  PF "php -r '
    require_once(\"config.inc\"); require_once(\"util.inc\");
    global \$config;
    \$cmds = [
      \"/usr/local/bin/suricata -D -c $YAML -i $IF -l $LOGDIR --pidfile /var/run/suricata-lab.pid\",
      \"nohup /usr/local/bin/suricata-eve-forward >/dev/null 2>&1 &\"
    ];
    if (!is_array(\$config[\"system\"][\"shellcmd\"])) \$config[\"system\"][\"shellcmd\"] = [];
    \$cur = \$config[\"system\"][\"shellcmd\"];
    \$added = 0;
    foreach (\$cmds as \$c) { if (!in_array(\$c, \$cur)) { \$cur[] = \$c; \$added++; } }
    \$config[\"system\"][\"shellcmd\"] = \$cur;
    if (\$added) { write_config(\"Sprint 6: boot Suricata IDS + eve forwarder\"); echo \"added \".\$added.\" shellcmd(s)\\n\"; }
    else echo \"shellcmds already present\\n\";
  '"
  ;;
*) echo "usage: $0 {deploy|start|stop|status|forward-on|forward-off|persist}"; exit 1;;
esac
