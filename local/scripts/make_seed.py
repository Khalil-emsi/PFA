"""Build a cloud-init seed ISO that configures a lab VM on its first boot."""
import argparse
import io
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
"""

# enp0s3 = VirtualBox adapter 1 (NAT), enp0s8 = adapter 2 (internal network)
NETWORK = """version: 2
ethernets:
  enp0s3:
    dhcp4: true
"""

NETWORK_INTERNAL = """  enp0s8:
    addresses: [{address}]
"""


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--hostname", required=True)
    parser.add_argument("--pubkey", required=True, type=Path)
    parser.add_argument("--address", help="static address on adapter 2, e.g. 10.10.99.1/24")
    parser.add_argument("--out", required=True, type=Path)
    args = parser.parse_args()

    network = NETWORK
    if args.address:
        network += NETWORK_INTERNAL.format(address=args.address)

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
