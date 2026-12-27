#!/usr/bin/env bash
# Installs the Wazuh agent on a Debian machine. Run as root; safe to run twice.
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive
version=4.14.12-1 conf=/var/ossec/etc/ossec.conf
if ! dpkg -s wazuh-agent >/dev/null 2>&1; then
  file=wazuh-agent_${version}_amd64.deb
  curl -fsSo /tmp/$file https://packages.wazuh.com/4.x/apt/pool/main/w/wazuh-agent/$file
  WAZUH_MANAGER=10.10.30.10 WAZUH_AGENT_NAME="$(hostname)" apt-get install -y -qq /tmp/$file >/dev/null
  rm /tmp/$file
fi
# The HR application and database log through Docker
if ! grep -q '/var/lib/docker/containers' $conf; then
  cat >> $conf <<'X'
<ossec_config>
  <localfile>
    <log_format>json</log_format>
    <location>/var/lib/docker/containers/*/*-json.log</location>
  </localfile>
</ossec_config>
X
fi
apt-mark hold wazuh-agent >/dev/null
systemctl enable -q wazuh-agent
systemctl restart wazuh-agent
systemctl is-active wazuh-agent
