#!/usr/bin/env bash
# Checks the local site in the BEFORE state. Every line must say ok.
here="$(dirname "$0")"; failed=0
on() { local port=$1; shift; timeout 25 bash "$here/lab-ssh.sh" "$port" "$@" 2>/dev/null; }
check() { if [ "$2" = "$3" ]; then echo "ok    $1"; else echo "FAIL  $1: expected '$2', got '$3'"; failed=1; fi; }
SERVER=2210 CLIENT=2211 KALI=2212 ROUTER="$(bash "$here/home-router.sh")"
ips='ip -4 -br addr show scope global | grep -vE "docker|br-" | awk "{print \$3}" | xargs'
# "open" if a TCP connection succeeds or is refused by a live host, "blocked" if nothing answers
probe() { echo "timeout 4 bash -c 'exec 3<>/dev/tcp/$1/$2' 2>/dev/null; [ \$? -eq 124 ] && echo blocked || echo open"; }

check "server address"                 "10.10.20.10/24" "$(on $SERVER "$ips")"
check "client address, from DHCP"      "10.10.10.10/24" "$(on $CLIENT "$ips")"
check "Kali address, from DHCP"        "10.10.10.66/24" "$(on $KALI "$ips")"
check "client opens the app"           "200" "$(on $CLIENT 'curl -s -m 8 -o /dev/null -w "%{http_code}" http://10.10.20.10/login')"
on $CLIENT 'curl -s -m 8 -o /dev/null -d "username=source-test&password=x" http://10.10.20.10/login'
check "app logs the real client IP"    "src=10.10.10.10" "$(on $SERVER 'sudo docker logs server-app-1 2>&1 | grep source-test | tail -1 | grep -o "src=.*"' | tr -d '\r')"
check "client resolves names"          "yes" "$(on $CLIENT 'getent hosts debian.org >/dev/null && echo yes')"
check "client reaches the internet"    "200" "$(on $CLIENT 'curl -sL -m 10 -o /dev/null -w "%{http_code}" https://deb.debian.org/')"
check "Kali reaches server SSH"        "open" "$(on $KALI "$(probe 10.10.20.10 22)")"
check "Kali reaches the admin zone"    "open" "$(on $KALI "$(probe 10.10.30.1 443)")"
check "Kali cannot reach this PC"      "blocked" "$(on $KALI "$(probe 10.0.2.2 445)")"
# This line proves that the router does answer, so that "blocked" means something
check "home router answers this PC"    "open" "$(bash -c "$(probe $ROUTER 80)")"
check "Kali cannot reach home network" "blocked" "$(on $KALI "$(probe $ROUTER 80)")"
check "server cannot reach home network" "blocked" "$(on $SERVER "$(probe $ROUTER 80)")"
# Nothing answers at this address, so only the firewall log can prove the block
on $KALI "$(probe 10.200.0.1 80)" >/dev/null
check "Kali cannot reach other 10.x networks" "yes" "$(timeout 15 bash "$here/pfsense-ssh.sh" "tail -2000 /var/log/filter.log | grep -q ',block,in,.*10.10.10.66,10.200.0.1,' && echo yes")"
check "firewall logs blocked attempts" "yes" "$(timeout 15 bash "$here/pfsense-ssh.sh" "grep -q ',block,in,.*10.10.10.66,$ROUTER,' /var/log/filter.log && echo yes")"
exit $failed
