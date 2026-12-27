#!/usr/bin/env bash
# Configures the Wazuh server for this lab. Run as root on pfa-wazuh; safe to run twice.
# BEFORE state: collect and store every log, with Wazuh's default rules only.
set -euo pipefail
conf=/var/ossec/etc/ossec.conf

# 1 GB for the indexer: the installer takes half of the machine's memory
sed -i -E 's/^-Xm(s|x).*/-Xm\11g/' /etc/wazuh-indexer/jvm.options

# Keep every event, including those that raise no alert, to prove what was (not) detected
sed -i -E 's#<logall_json>no<#<logall_json>yes<#' $conf

# Vulnerability scanning is not part of this study and is heavy for one processor
sed -i '/<vulnerability-detection>/,/<\/vulnerability-detection>/ s#<enabled>yes<#<enabled>no<#' $conf

# Firewall logs sent by pfSense
if ! grep -q 'pfSense logs' $conf; then
  cat >> $conf <<'X'
<!-- pfSense logs -->
<ossec_config>
  <remote>
    <connection>syslog</connection>
    <port>514</port>
    <protocol>udp</protocol>
    <allowed-ips>10.10.30.1</allowed-ips>
  </remote>
</ossec_config>
X
fi

# On this PC they can need more than their default limits to start (45 seconds and 3 minutes)
for service in wazuh-manager wazuh-indexer; do
  mkdir -p /etc/systemd/system/$service.service.d
  printf '[Service]\nTimeoutStartSec=600\n' > /etc/systemd/system/$service.service.d/slow-start.conf
done
systemctl daemon-reload

# An accidental upgrade in the middle of the project would change the measurements
apt-mark hold wazuh-manager wazuh-indexer wazuh-dashboard >/dev/null

# Remove the vulnerability database (11 GB), unused now that the scanner is off, and the installation packages
systemctl stop wazuh-manager
rm -rf /var/ossec/queue/vd/feed /var/ossec/queue/vd_updater
apt-get clean

systemctl restart wazuh-indexer
systemctl start wazuh-manager
systemctl is-active wazuh-indexer wazuh-manager wazuh-dashboard filebeat
