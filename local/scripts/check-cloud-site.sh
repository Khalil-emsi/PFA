#!/usr/bin/env bash
# Checks the tunnel and the cloud site in the BEFORE state. Every line must say ok.
# The groups do not depend on each other, so they run at the same time.
here="$(cd "$(dirname "$0")" && pwd)"; root="$here/../.."
out="$(mktemp -d)"; trap 'rm -rf "$out"' EXIT
on() { local port=$1; shift; timeout 30 bash "$here/lab-ssh.sh" "$port" "$@" 2>/dev/null; }
cloud() { timeout 40 bash "$here/cloud-ssh.sh" "$@" 2>/dev/null | tr -d '\r'; }
pf() { timeout 40 bash "$here/pfsense-ssh.sh" "$@" 2>/dev/null; }
check() { if [ "$2" = "$3" ]; then echo "ok    $1"; else echo "FAIL  $1: expected '$2', got '$3'"; fi; }
CLIENT=2211 KALI=2212 APP=10.20.2.10 HOME_ROUTER="$(bash "$here/home-router.sh")"
# open = connected, blocked = no answer, refused = reached the machine but nothing listens
probe() { echo "timeout 5 bash -c 'exec 3<>/dev/tcp/$1/$2' 2>/dev/null; case \$? in 0) echo open;; 124) echo blocked;; *) echo refused;; esac"; }

public_ip="$("$root/tools/terraform/terraform.exe" -chdir="$(cygpath -m "$root")/terraform/site" output -raw gateway_public_ip 2>/dev/null)"
[[ "$public_ip" =~ ^[0-9.]+$ ]] || { echo "FAIL  the cloud site does not exist; run cloud.sh up"; exit 1; }

access() {
  echo "--- access"
  check "client opens the cloud app"          "200" "$(on $CLIENT "curl -s -m 12 -o /dev/null -w '%{http_code}' http://$APP/login")"
  local user="cloud$RANDOM$RANDOM"
  on $CLIENT "curl -s -m 12 -o /dev/null -d 'username=$user&password=x' http://$APP/login"
  check "cloud app logs the real client IP"   "src=10.10.10.10" "$(cloud app "sudo docker logs app-app-1 2>&1 | grep $user | tail -1 | grep -o 'src=[0-9.]*'")"
  check "Kali reaches the cloud database"     "open" "$(on $KALI "$(probe $APP 5432)")"
  check "cloud server reaches the internet"   "200" "$(cloud app 'curl -sL -m 12 -o /dev/null -w "%{http_code}" https://deb.debian.org/')"
}
isolation() {
  echo "--- isolation"
  check "cloud app has no public address"     "none" "$(cloud app 'T=$(curl -s -m 5 -X PUT -H "X-aws-ec2-metadata-token-ttl-seconds: 60" http://169.254.169.254/latest/api/token); [ "$(curl -s -m 5 -o /dev/null -w "%{http_code}" -H "X-aws-ec2-metadata-token: $T" http://169.254.169.254/latest/meta-data/public-ipv4)" = 404 ] && echo none || echo present')"
  # The first line proves that the router does answer, so that "blocked" means something.
  check "home router answers this PC"         "open" "$(bash -c "$(probe $HOME_ROUTER 80)")"
  check "cloud cannot reach the home network" "blocked" "$(cloud app "$(probe $HOME_ROUTER 80)")"
}
scan() {
  # From this PC, outside the tunnel. control=1 (1.1.1.1:443) proves that the scan can see an open port.
  check "no TCP port open from the internet"  "control=1 open=0 tested=1050" "$(python "$(cygpath -m "$here")/tcp-scan.py" "$public_ip" | tr -d '\r')"
}
encryption() {
  # The same login is captured on both sides of pfSense: readable inside the tunnel, unreadable on the internet side.
  echo "--- encryption"
  local marker="marker$RANDOM$RANDOM"
  pf 'rm -f /tmp/in.pcap /tmp/out.pcap
  nohup timeout 12 tcpdump -U -s 0 -i tun_wg0 -w /tmp/in.pcap >/dev/null 2>&1 &
  nohup timeout 12 tcpdump -U -s 0 -i em0 -w /tmp/out.pcap host '"$public_ip"' >/dev/null 2>&1 &
  sleep 1'
  on $CLIENT "curl -s -m 8 -o /dev/null -d 'username=$marker&password=x' http://$APP/login"
  sleep 12
  check "login readable inside the tunnel"      "yes" "$(pf "grep -qa $marker /tmp/in.pcap && echo yes || echo no")"
  check "login unreadable on the internet side" "no" "$(pf "[ -s /tmp/out.pcap ] || echo 'nothing captured'; grep -qa $marker /tmp/out.pcap && echo yes || echo no")"
  check "internet side carries only WireGuard"  "yes" "$(pf 'all=$(tcpdump -nr /tmp/out.pcap 2>/dev/null | wc -l); wg=$(tcpdump -nr /tmp/out.pcap udp port 51820 2>/dev/null | wc -l); [ $all -gt 0 ] && [ $all -eq $wg ] && echo yes || echo "$wg of $all packets"')"
  pf 'rm -f /tmp/in.pcap /tmp/out.pcap'
}

groups="access isolation scan encryption"
for g in $groups; do $g > "$out/$g" & done; wait
for g in $groups; do cat "$out/$g"; done
! grep -rq '^FAIL' "$out"
