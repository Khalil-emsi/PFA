#!/usr/bin/env bash
# Sprint 6 detection: deploy the pfSense + attack Wazuh rules and wire the automatic
# response, idempotently, on the Wazuh manager (admin zone, SSH forward 2213).
#   - pushes the custom decoders and rules
#   - excludes the built-in FreePBX decoder/rules: their very broad prematch otherwise
#     swallows pfSense filterlog lines (which arrive over syslog without a hostname),
#     and FreePBX/Asterisk is not part of this lab
#   - loads user decoders before the built-ins
#   - adds an active response: firewall-drop on rule 100202 (Keycloak brute force = A2)
# Run after identity.sh wazuh (which installs the Keycloak decoder/rules and the agent
# localfile). Re-runnable.
set -euo pipefail
root="$(cd "$(dirname "$0")/../.." && pwd)"
ssh_wazuh() { bash "$root/local/scripts/lab-ssh.sh" 2213 "$@"; }

echo "pushing custom decoders and rules..."
for f in keycloak-decoders pfsense-decoders suricata-decoders; do
  ssh_wazuh "cat > /tmp/$f.xml" < "$root/local/wazuh/$f.xml"
done
for f in keycloak-rules attacks-rules suricata-rules; do
  ssh_wazuh "cat > /tmp/$f.xml" < "$root/local/wazuh/$f.xml"
done

ssh_wazuh 'sudo bash -s' <<'EOF'
set -e
cp /tmp/keycloak-decoders.xml /tmp/pfsense-decoders.xml /tmp/suricata-decoders.xml /var/ossec/etc/decoders/
cp /tmp/keycloak-rules.xml /tmp/attacks-rules.xml /tmp/suricata-rules.xml /var/ossec/etc/rules/
chown wazuh:wazuh /var/ossec/etc/decoders/keycloak-decoders.xml /var/ossec/etc/decoders/pfsense-decoders.xml \
                  /var/ossec/etc/decoders/suricata-decoders.xml \
                  /var/ossec/etc/rules/keycloak-rules.xml /var/ossec/etc/rules/attacks-rules.xml \
                  /var/ossec/etc/rules/suricata-rules.xml
python3 - <<'PY'
p="/var/ossec/etc/ossec.conf"; s=open(p).read(); changed=False
# 1) user decoders before the built-ins
lines=s.split("\n")
e=next((i for i,l in enumerate(lines) if "<decoder_dir>etc/decoders</decoder_dir>" in l), None)
r=next((i for i,l in enumerate(lines) if "<decoder_dir>ruleset/decoders</decoder_dir>" in l), None)
if e is not None and r is not None and e>r:
    ln=lines.pop(e); r=next(i for i,l in enumerate(lines) if "<decoder_dir>ruleset/decoders</decoder_dir>" in l)
    lines.insert(r,ln); s="\n".join(lines); changed=True
# 2) exclude the FreePBX decoder and rules
if "0495-freepbs_decoders.xml" not in s:
    a="    <decoder_dir>ruleset/decoders</decoder_dir>"
    s=s.replace(a, a+"\n    <decoder_exclude>ruleset/decoders/0495-freepbs_decoders.xml</decoder_exclude>",1); changed=True
if "0715-freepbx_rules.xml" not in s:
    a="    <rule_dir>ruleset/rules</rule_dir>"
    s=s.replace(a, a+"\n    <rule_exclude>ruleset/rules/0715-freepbx_rules.xml</rule_exclude>",1); changed=True
# 3) active response: firewall-drop on rule 100202 (A2 brute force)
if "<rules_id>100202</rules_id>" not in s:
    block="""
  <active-response>
    <command>firewall-drop</command>
    <location>local</location>
    <rules_id>100202</rules_id>
    <timeout>600</timeout>
  </active-response>
"""
    i=s.rfind("</ossec_config>"); s=s[:i]+block+"\n"+s[i:]; changed=True
open(p,"w").write(s); print("ossec.conf " + ("updated" if changed else "already current"))
PY
/var/ossec/bin/wazuh-analysisd -t 2>&1 | grep -iE "error|critical" && { echo "RULESET ERROR"; exit 1; } || echo "ruleset OK"
systemctl restart wazuh-manager
EOF
echo "detection deployed."
