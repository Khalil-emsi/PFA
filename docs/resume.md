# Where we stopped

Sprint 4 complete, 27 December 2026. Last complete sprint: 3, tag `sprint3-done`. VM snapshots: `wazuh-ready`, `wazuh-ready-2` for `pfa-wazuh`, `containment-ready` for `pfa-pfsense`.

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

## Next: Sprint 5 (identity and access)

Keycloak with MFA and roles, Nginx + oauth2-proxy in front of both apps. Can be prepared on a separate VM without disturbing the BEFORE snapshots. Do not change VM memory sizes, or the AFTER performance comparison breaks.

If the tunnel stops during a cloud session: see [cloud-site.md](cloud-site.md#if-the-tunnel-stops).

The full list is in [sprints.md](sprints.md).
