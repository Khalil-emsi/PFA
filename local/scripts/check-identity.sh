#!/usr/bin/env bash
# Checks the Sprint 5 "Done when" conditions. Run from the PC with the lab (and, for the
# cloud checks, the cloud site) running, after  identity.sh local  (and  identity.sh cloud).
# Most checks run on the client VM, which resolves pfa.lab and trusts the lab CA.
set -uo pipefail
root="$(cd "$(dirname "$0")/../.." && pwd)"
. "$root/secrets/identity.env"
ca=/usr/local/share/ca-certificates/pfa-lab.crt
pass=0; fail=0
ssh_client() { bash "$root/local/scripts/lab-ssh.sh" 2211 "$@"; }
ssh_server() { bash "$root/local/scripts/lab-ssh.sh" 2210 "$@"; }
ok()  { echo "  PASS  $1"; pass=$((pass+1)); }
no()  { echo "  FAIL  $1"; fail=$((fail+1)); }
chk() { if [ "$1" = "$2" ]; then ok "$3 ($1)"; else no "$3 (got '$1', want '$2')"; fi; }

echo "== Reachability and the SSO gate =="
code=$(ssh_client "curl -s -o /dev/null -w '%{http_code}' --cacert $ca https://rh.pfa.lab/ -m 15")
[ "$code" = 302 ] || [ "$code" = 200 ] && ok "rh.pfa.lab answers behind the proxy ($code)" || no "rh.pfa.lab ($code)"
loc=$(ssh_client "curl -s -o /dev/null -w '%{redirect_url}' --cacert $ca https://rh.pfa.lab/ -m 15")
case "$loc" in *sso.pfa.lab*|*oauth2*) ok "unauthenticated request is sent to SSO";; *) no "no SSO redirect ($loc)";; esac

echo "== Direct access to the app is closed (cannot bypass the proxy) =="
raw=$(ssh_client "curl -s -o /dev/null -w '%{http_code}' http://10.10.20.10/ -m 8; echo \" rc=\$?\"")
case "$raw" in *rc=7*|*000*) ok "app :80 on the server VM refuses direct connections ($raw)";; *) no "app still answers on :80 ($raw)";; esac
ipcode=$(ssh_client "curl -sk -o /dev/null -w '%{http_code}' https://10.10.20.10/ -m 8; echo \" rc=\$?\"")
case "$ipcode" in *rc=52*|*rc=56*|*000*|*404*) ok "https by IP without a lab name returns nothing ($ipcode)";; *) no "unexpected on https IP ($ipcode)";; esac

echo "== Keycloak realm enforces MFA and brute-force protection =="
tok=$(ssh_client "curl -s --cacert $ca -d client_id=admin-cli -d username=$KC_ADMIN --data-urlencode password=$KC_ADMIN_PASSWORD -d grant_type=password https://sso.pfa.lab/realms/master/protocol/openid-connect/token -m 15" | grep -o '"access_token":"[^"]*"' | cut -d'"' -f4)
if [ -n "$tok" ]; then
  ok "obtained a Keycloak admin token"
  realm=$(ssh_client "curl -s --cacert $ca -H 'Authorization: Bearer $tok' https://sso.pfa.lab/admin/realms/pfa -m 15")
  echo "$realm" | grep -q '"bruteForceProtected":true' && ok "brute-force protection is on" || no "brute-force protection is off"
  ra=$(ssh_client "curl -s --cacert $ca -H 'Authorization: Bearer $tok' https://sso.pfa.lab/admin/realms/pfa/authentication/required-actions/CONFIGURE_TOTP -m 15")
  echo "$ra" | grep -q '"defaultAction":true' && ok "every user must enrol TOTP (MFA required)" || no "TOTP is not a default required action"
else
  no "could not get an admin token (Keycloak up? realm imported?)"
fi

echo "== A failed login reaches Wazuh =="
since=$(date -u +%s)
ssh_client "jar=\$(mktemp); page=\$(curl -s --cacert $ca -c \$jar -b \$jar -L 'https://rh.pfa.lab/oauth2/start?rd=%2F' -m 20); \
  action=\$(printf '%s' \"\$page\" | grep -oiE 'action=\"[^\"]+\"' | head -1 | sed -e 's/^action=\"//' -e 's/\"\$//' -e 's/\&amp;/\&/g'); \
  curl -s --cacert $ca -c \$jar -b \$jar -o /dev/null --data-urlencode username=amina --data-urlencode password=DefinitelyWrong123 \"\$action\" -m 20; rm -f \$jar" >/dev/null 2>&1
sleep 8
# Count Wazuh alerts from our Keycloak rule (100201) raised since this run started.
n=$(bash "$root/local/scripts/lab-ssh.sh" 2213 "sudo awk -v s=$since '/\"id\":\"100201\"/{print}' /var/ossec/logs/alerts/alerts.json 2>/dev/null | python3 -c \"import sys,json,calendar,time
c=0
for l in sys.stdin:
    try: t=json.loads(l)['timestamp']
    except: continue
    e=calendar.timegm(time.strptime(t[:19],'%Y-%m-%dT%H:%M:%S'))
    if e>=int('$since'): c+=1
print(c)\"" 2>/dev/null)
[ "${n:-0}" -ge 1 ] && ok "Keycloak failed login raised Wazuh alert 100201 (x$n)" || no "no Keycloak alert 100201 since the test started"

echo
echo "server-VM containers:"; ssh_server 'sudo docker ps --format "  {{.Names}}  {{.Status}}"' 2>/dev/null
echo
echo "PASS=$pass  FAIL=$fail"
[ "$fail" -eq 0 ]
