# Zero Trust hybrid network: design

**Working title:** Conception et mise en œuvre d'une architecture réseau hybride sécurisée selon le modèle Zero Trust

## Goal

Show, with measurements, that a hybrid network (local site + AWS) designed on Zero Trust principles blocks or detects attacks that succeed on a network that trusts everything inside it.

**Research question:** how much does Zero Trust reduce what an attacker can reach from one compromised machine, and what does it cost in performance?

## Out of scope

- High availability, multi-region, Kubernetes
- Device health checks (a real Zero Trust element; to be listed as a limitation in the report)
- Attacks on anything other than this lab

## Architecture

```
 LOCAL SITE (VirtualBox)                              AWS (eu-north-1)
 +-----------------------------+                +-----------------------------+
 | USERS   10.10.10.0/24       |                | PUBLIC   10.20.1.0/24       |
 |   client, Kali (attacker)   |   WireGuard    |   gateway: WireGuard, NAT,  |
 | SERVERS 10.10.20.0/24       |   10.99.0.0/30 |   Nginx + oauth2-proxy      |
 |   Keycloak, internal app    |<==============>|                             |
 | ADMIN   10.10.30.0/24       |                | PRIVATE  10.20.2.0/24       |
 |   Wazuh                     |                |   web app + PostgreSQL      |
 |        pfSense + Suricata   |                |   (no public IP)            |
 +-----------------------------+                +-----------------------------+
```

The only port open to the internet is WireGuard (UDP 51820). pfSense starts the tunnel, so the home router needs no port forwarding.

| Zero Trust role (NIST SP 800-207) | Component |
|---|---|
| Decides who gets access | Keycloak: identity, MFA, roles |
| Enforces access to applications | Nginx + oauth2-proxy |
| Enforces access between networks | pfSense rules, AWS security groups |
| Observes and feeds back | Suricata, Wazuh |

## Virtual machines

The PC has 20 GB of RAM, so this budget is tight. The first plan needed 13 GB; the sizes below come from [measurements](environment.md) made on 26 December 2026. Do not change them between the BEFORE and AFTER measurements.

| VM | RAM | Zone |
|---|---|---|
| pfSense | 1.5 GB | all |
| Light Linux client | 0.75 GB | users |
| Kali | 1 GB | users |
| Server (Keycloak, internal app, in Docker) | 1.5 GB | servers |
| Wazuh, all-in-one | 4 GB | admin |
| **Total** | **8.75 GB** | |

VM disks go on `X:` (252 GB free), not `C:` (16 GB free).

## The two states compared

| | BEFORE: implicit trust | AFTER: Zero Trust |
|---|---|---|
| Between zones | everything allowed | denied by default, explicit exceptions |
| Applications | reached directly, password only | through the proxy, SSO + MFA + role |
| SSH | passwords, from any zone | keys only, from admin zone only |
| Cloud security groups | all traffic allowed from the tunnel and VPC | only the required ports |
| Suricata | off | on, alerting then blocking |
| Wazuh | collecting only, default rules | custom rules and automatic response |

The BEFORE state is permissive only inside the lab. It is never exposed to the internet.

## Approaches considered

| Decision | Chosen | Rejected | Reason |
|---|---|---|---|
| Tunnel | WireGuard on a small EC2 instance | AWS Site-to-Site VPN | The managed VPN is billed for every hour it is connected |
| Private subnet internet access | NAT on the gateway instance | AWS NAT Gateway | Same cost reason |
| Cloud deployment | Terraform | AWS console | Reproducible, and can be destroyed when idle |
| Local services | Docker Compose | Manual installation | Reproducible |

Known weakness: the gateway is a single point of failure. Acceptable in a lab; to be discussed in the report.
