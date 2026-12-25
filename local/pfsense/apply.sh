#!/usr/bin/env bash
# Apply configure.php to the running pfSense over SSH, then reboot it.
# First installation only: SSH is still off, see docs/local-site.md.
set -euo pipefail
root="$(cd "$(dirname "$0")/../.." && pwd)"
python - "$root" <<'P' | bash "$root/local/scripts/pfsense-ssh.sh" 'cat > /root/settings.json'
import json, sys
from pathlib import Path
s = Path(sys.argv[1].replace("/x/", "X:/", 1)) / "secrets"
print(json.dumps({"password": (s / "pfsense-admin.txt").read_text().strip(), "ssh_key": (s / "lab_ed25519.pub").read_text().strip()}))
P
bash "$root/local/scripts/pfsense-ssh.sh" 'cat > /root/configure.php' < "$root/local/pfsense/configure.php"
bash "$root/local/scripts/pfsense-ssh.sh" 'php /root/configure.php /root/settings.json; code=$?; rm -f /root/settings.json; [ $code -eq 0 ] && shutdown -r now'
