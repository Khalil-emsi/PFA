# Flow matrix (AFTER state)

Every flow the system needs, by origin zone. Anything not listed is denied by
default and logged. Return traffic is stateful, so only the initiating direction
is listed. The containment block (never leave the lab, to private networks outside
the lab) stays first on every zone.

Zones: **USERS** 10.10.10.0/24 (client 10.10.10.10, Kali 10.10.10.66) ·
**SERVERS** 10.10.20.0/24 (server 10.10.20.10: Keycloak/SSO, RH app, proxies) ·
**ADMIN** 10.10.30.0/24 (Wazuh 10.10.30.10) ·
**CLOUD** via tunnel (gateway 10.20.1.10, app 10.20.2.10) · **WAN** VirtualBox NAT.

| # | Source | Destination | Port | Reason |
|---|---|---|---|---|
| 1 | USERS | server 10.10.20.10 | tcp 443 | RH app (`rh.pfa.lab`) and SSO (`sso.pfa.lab`) |
| 2 | USERS | gateway 10.20.1.10 | tcp 443 | Finance portal (`finance.pfa.lab`, cloud) |
| 3 | USERS | pfSense (opt1) | udp/tcp 53 | DNS (Unbound) |
| 4 | SERVERS | Wazuh 10.10.30.10 | tcp 1514–1515 | Wazuh agent → manager |
| 5 | SERVERS | pfSense (opt2) | udp/tcp 53 | DNS |
| 6 | ADMIN | any zone | tcp 22 | SSH management (keys only) |
| 7 | ADMIN | server 10.10.20.10 | tcp 443 | reach the apps |
| 8 | ADMIN | gateway 10.20.1.10 | tcp 443 | reach the Finance portal |
| 9 | ADMIN | pfSense (lan) | udp/tcp 53, tcp 443 | DNS and the pfSense web GUI |
| 10 | ADMIN | any | icmp | diagnostics (ping) |
| 11 | CLOUD | server 10.10.20.10 | tcp 443 | gateway oauth2-proxy → SSO (token exchange) |
| 12 | CLOUD | Wazuh 10.10.30.10 | tcp 1514–1515 | cloud Wazuh agents → manager |
| 13 | WAN (this PC) | pfSense wanip | tcp 22, 443 | management from the host |
| 14 | WAN (this PC) | pfSense wanip | tcp 2210–2213 → :22 | SSH forwards to the VMs (out-of-band console) |

SSH is keys only and, between zones, originates **only from ADMIN** (row 6). The
WAN forwards (row 14) are the operator's out-of-band console, analogous to a
hypervisor console; they are not lateral movement between zones.

## What this blocks (the attacks)

- **A1 scan** (Kali in USERS): only USERS→server:443 and USERS→cloud:443 are open,
  so a scan of any other host or port is dropped and logged.
- **A2 brute force**: Kali→server:22 is denied (SSH is ADMIN-only); the RH login is
  reachable on 443 but stopped by SSO + MFA + Keycloak brute-force lockout.
- **A3 lateral movement**: Kali→server:22 denied; and server→cloud:5432 is not a
  listed flow, so even a foothold on the server cannot reach the cloud database.
- **A4 exfiltration**: the cloud database (5432) is reachable only by the cloud app
  (Docker-internal); no zone and no security group allows it from outside.

## AWS security groups (same list, cloud side)

| Resource | Port | From | Reason |
|---|---|---|---|
| gateway | udp 51820 | 0.0.0.0/0 | WireGuard tunnel |
| gateway | tcp 22 | admin 10.10.30.0/24 (via tunnel) | SSH management |
| app | tcp 8000 | gateway host 10.20.1.10/32 | Finance portal, via the proxy only |
| app | tcp 22 | admin 10.10.30.0/24 (via tunnel) | SSH management |
| app | all | VPC 10.20.0.0/16 | gateway proxy and NAT return traffic |

Removed from the BEFORE state: app tcp 5432 and tcp 22 open to the whole local site
and tunnel; app port 8000 open to the gateway security group (which let forwarded
local traffic bypass the proxy). The database has no ingress rule of its own.
