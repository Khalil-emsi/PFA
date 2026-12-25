"""Build a cloud-init seed ISO that configures a lab VM on its first boot."""
import argparse
import io
import ipaddress
from pathlib import Path

import pycdlib

USER_DATA = """#cloud-config
hostname: {hostname}
users:
  - name: lab
    shell: /bin/bash
    sudo: ALL=(ALL) NOPASSWD:ALL
    lock_passwd: true
    ssh_authorized_keys:
      - {pubkey}
ssh_pwauth: false
# Kali ships this service disabled, which leaves the network down after a reboot
runcmd:
  - systemctl enable netplan-configure.service || true
"""

# Adapter 1 (NAT) is only used to install software. It is unplugged afterwards, so
# the lab route, which has a higher metric, takes over and goes through pfSense.
NETWORK = """version: 2
ethernets:
  mgmt:
    match: {{macaddress: "{mgmt_mac}"}}
    dhcp4: true
    dhcp4-overrides: {{route-metric: 100}}
    optional: true
"""

LAB_DHCP = """  lab:
    match: {{macaddress: "{lab_mac}"}}
    dhcp4: true
    dhcp4-overrides: {{route-metric: 500}}
    optional: true
"""

LAB_STATIC = """  lab:
    match: {{macaddress: "{lab_mac}"}}
    addresses: ["{address}"]
    nameservers: {{addresses: ["{gateway}"]}}
    routes: [{{to: 0.0.0.0/0, via: "{gateway}", metric: 500}}]
    optional: true
"""


def mac(value: str) -> str:
    """Turn VirtualBox's 0800275C64B3 into 08:00:27:5c:64:b3."""
    return ":".join(value[i:i + 2] for i in range(0, 12, 2)).lower()


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--hostname", required=True)
    parser.add_argument("--pubkey", required=True, type=Path)
    parser.add_argument("--mgmt-mac", required=True, type=mac)
    parser.add_argument("--lab-mac", required=True, type=mac)
    parser.add_argument("--address", help="static lab address, e.g. 10.10.20.10/24 (default: DHCP)")
    parser.add_argument("--out", required=True, type=Path)
    args = parser.parse_args()

    network = NETWORK.format(mgmt_mac=args.mgmt_mac)
    if args.address:
        # pfSense always has the first address of the zone
        gateway = str(ipaddress.ip_interface(args.address).network[1])
        network += LAB_STATIC.format(lab_mac=args.lab_mac, address=args.address, gateway=gateway)
    else:
        network += LAB_DHCP.format(lab_mac=args.lab_mac)

    files = {
        "user-data": USER_DATA.format(
            hostname=args.hostname, pubkey=args.pubkey.read_text().strip()
        ),
        "meta-data": f"instance-id: {args.hostname}\nlocal-hostname: {args.hostname}\n",
        "network-config": network,
    }

    iso = pycdlib.PyCdlib()
    iso.new(interchange_level=3, joliet=3, rock_ridge="1.09", vol_ident="cidata")
    for index, (name, text) in enumerate(files.items()):
        data = text.encode()
        iso.add_fp(
            io.BytesIO(data), len(data), f"/FILE{index}.;1",
            rr_name=name, joliet_path=f"/{name}",
        )
    iso.write(str(args.out))
    iso.close()


if __name__ == "__main__":
    main()
