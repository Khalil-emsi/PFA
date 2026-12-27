# Where we stopped

Sprint 5 complete, 27 December 2026. Last tag: `before` (BEFORE state). VM snapshots: `wazuh-ready`, `wazuh-ready-2` for `pfa-wazuh`, `containment-ready` for `pfa-pfsense`.

## State

- **Local site:** complete, shut down. 15 of 15 checks pass.
- **AWS:** site deleted, nothing billable left. Only the budget alert remains.
- **Tunnel:** configured on pfSense, disabled until the cloud site exists again.
- **Sprint 3:** complete. The cloud site was rebuilt from the code and passes its 11 checks: see [cloud-site.md](cloud-site.md#results).

## To resume

From Git Bash, in `X:\PFA`:

```bash
aws login --profile aws-toolkit
bash local/scripts/lab.sh start
bash local/scripts/cloud.sh up             # starts using credits, about $0.04 per hour
bash local/pfsense/apply.sh                # connects the tunnel; pfSense restarts
bash local/scripts/cloud.sh deploy         # installs the app on AWS
bash local/scripts/cloud.sh agents         # installs the Wazuh agent on both cloud servers
bash local/scripts/check-local-site.sh
bash local/scripts/check-cloud-site.sh
bash local/scripts/check-monitoring.sh
```

At the end of a session:

```bash
bash local/scripts/cloud.sh down
bash local/pfsense/apply.sh                # disables the tunnel
bash local/scripts/lab.sh stop
```

## Sprint 4 complete

All of Sprint 4 is done and measured: Wazuh on this PC collecting both sites, BEFORE performance ([results](../results/README.md)) and the four attacks ([results/before.csv](../results/before.csv), evidence in [results/evidence/](../results/evidence/)). VM snapshots `before`, git tag `before`.

**BEFORE, in one line:** from one compromised PC the attacker scans both sites, guesses two weak passwords, moves to the cloud database and exfiltrates it (including password hashes). With default rules Wazuh alerts only on the SSH brute force; the scan, the app login brute force and the exfiltration are collected but not alerted.

## Sprint 5 complete

Identity and access is built and verified on both sites (the AFTER identity stack). Keycloak (`sso.pfa.lab`) with a lab CA, roles `employee`/`finance`/`admin` as Keycloak groups, forced TOTP and brute-force protection, and Nginx + oauth2-proxy in front of the local RH app (`rh.pfa.lab`) and the cloud Finance portal (`finance.pfa.lab`). Evidence in [results/evidence/sprint5/](../results/evidence/sprint5/).

**AFTER identity, in one line:** no app opens without a verified identity and the right role — a correct password still stops at MFA, and an `employee` is refused the Finance portal (403) while a `finance` user is let in (200); the apps cannot be reached by bypassing the proxy, and failed Keycloak logins raise a Wazuh alert (rule 100201).

Deploy / redeploy the identity stack (local lab up, cloud up, tunnel connected):

```bash
bash local/scripts/identity.sh local      # CA + Keycloak/proxies on the server, Wazuh rules, client CA
bash local/scripts/identity.sh cloud      # Finance app + gateway proxy (needs the cloud site + tunnel)
bash local/scripts/check-identity.sh      # 8 local checks
```

Access matrix: `rh.pfa.lab` = employee, finance, admin; `finance.pfa.lab` = finance, admin only.

Note (AWS, fixed this session): the gateway ENI needs `source_dest_check = false` (now in `terraform/site/servers.tf`) or the local site cannot reach the cloud at all; and the app's port-8000 rule allows `10.20.1.10/32` (the gateway host), not the gateway security group, so the local site cannot bypass the proxy.

## Next: Sprint 6 (segmentation and detection)

Flow matrix, pfSense deny-by-default (allow admin first), AWS security groups down to the required flows, SSH from the admin zone only, Suricata alert→block, Wazuh rules for A1–A4 with an automatic block for A2, a Wazuh dashboard, then snapshot and tag `after`. Do not change VM memory sizes, or the AFTER performance comparison breaks.

If the tunnel stops during a cloud session: see [cloud-site.md](cloud-site.md#if-the-tunnel-stops).

The full list is in [sprints.md](sprints.md).
