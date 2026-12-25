# Cloud site

Region `eu-north-1`, written in Terraform (`terraform/site/`). The budget alert is kept apart in `terraform/`, so deleting the site does not delete the alert.

| Element | Detail |
|---|---|
| Network (VPC) | 10.20.0.0/16 |
| Public subnet | 10.20.1.0/24, contains the gateway only |
| Private subnet | 10.20.2.0/24, no public address |
| `pfa-gateway` | t3.micro, 10.20.1.10 and a fixed public address: WireGuard and NAT |
| `pfa-app` | t3.small, 10.20.2.10: HR application and PostgreSQL |
| Tunnel | 10.99.0.0/30: gateway .1, pfSense .2 |

## Security choices

- WireGuard (UDP 51820) is the only port open to the internet, in both states. WireGuard does not answer packets signed with an unknown key.
- Inside the tunnel, the BEFORE state trusts everything, and the database port is reachable. Sprint 6 restricts this.
- The tunnel keeps real source addresses, so logs show which local machine did what.
- Disks are encrypted, the metadata service requires IMDSv2, and the servers have no AWS permissions to steal.
- **Known limit:** the gateway's WireGuard private key is passed in its startup data, so anyone with read access to the AWS project can see it. In production it would be kept in a secrets manager.

## Cost

On-demand prices for `eu-north-1`, read from the AWS price list on 25 December 2026, before credits.

| Item | Per hour |
|---|---|
| t3.micro | $0.0108 |
| t3.small | $0.0216 |
| Public IPv4 address | $0.0050 |
| 20 GB of gp3 disk ($0.0836 per GB-month) | $0.0023 |
| **Total** | **$0.0397** |

| Situation | Cost |
|---|---|
| A 4-hour session | about $0.16 |
| 20 such sessions | about $3.20 |
| Left on for a month | about $29 |
| Switched off but not deleted, for a month | about $5 |

Data transfer is not included. The servers switch themselves off 8 hours after starting, but the address and disks are still billed until the site is deleted.

## Commands

From Git Bash, at the project root, after `aws login --profile aws-toolkit`:

```bash
bash local/scripts/cloud.sh plan      # preview only
bash local/scripts/cloud.sh up        # create
bash local/pfsense/apply.sh           # connect the tunnel (the lab must be running)
bash local/scripts/cloud.sh deploy    # install the app
bash local/scripts/cloud-ssh.sh app 'hostname'
bash local/scripts/cloud.sh status
bash local/scripts/cloud.sh down      # delete everything at the end of a session
```

## Checked before creating anything

- Terraform preview accepted by AWS: 22 items to create.
- AWS dry runs: this project may create the network, the public address and both server types.
- The gateway's startup file, booted on a local Debian 13 VM: WireGuard, NAT and auto-off active; a simulated pfSense connected and reached 10.20.2.10 through the tunnel.
