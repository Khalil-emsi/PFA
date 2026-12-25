#!/usr/bin/env bash
# Apply configure.php to the running pfSense over SSH, then reboot it.
# Run it again after each "cloud.sh up", because the cloud gateway gets a new public address.
# First installation only: SSH is still off, see docs/local-site.md.
set -euo pipefail
root="$(cd "$(dirname "$0")/../.." && pwd)"
pf() { bash "$root/local/scripts/pfsense-ssh.sh" "$@"; }

gateway_ip="$("$root/tools/terraform/terraform.exe" -chdir="$(cygpath -m "$root")/terraform/site" output -raw gateway_public_ip 2>/dev/null | grep -oE '^[0-9.]+$' || true)"
echo "cloud gateway: ${gateway_ip:-none, tunnel disabled}"

pf 'pkg info -q | grep -q pfSense-pkg-WireGuard || pkg install -y pfSense-pkg-WireGuard >/dev/null'
python - "$(cygpath -m "$root")" "$gateway_ip" <<'P' | pf 'umask 077; cat > /root/settings.json'
import json, sys
from pathlib import Path
read = lambda name: (Path(sys.argv[1]) / "secrets" / name).read_text().strip()
print(json.dumps({
    "password": read("pfsense-admin.txt"), "ssh_key": read("lab_ed25519.pub"),
    "wg_private_key": read("wg-pfsense.key"), "wg_public_key": read("wg-pfsense.pub"),
    "gateway_public_key": read("wg-gateway.pub"), "gateway_ip": sys.argv[2],
}))
P
pf 'cat > /root/configure.php' < "$root/local/pfsense/configure.php"
pf 'php /root/configure.php /root/settings.json; code=$?; rm -f /root/settings.json; [ $code -eq 0 ] && shutdown -r now' | head -1
