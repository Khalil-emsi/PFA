# Where we stopped

Sprint 6 complete (full AFTER state), 27 December 2026. Tags: `before`, `after`. VM snapshots: `before` and `after` on all five VMs (plus `pre-sprint6-segmentation` and `pre-suricata` rollback points on pfSense).

## State

- **Local site:** complete, shut down. 15 of 15 checks pass.
- **AWS:** site deleted at end of this session (`terraform destroy`, 22 resources), nothing billable left — verified no instances, EIPs or non-default VPCs in `eu-north-1`. Only the budget alert remains. **Ask before recreating it.**
- **Local VMs:** left running in the AFTER state; `after` snapshot taken on all five. pfSense keeps the tunnel configured (no peer until AWS is rebuilt).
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

Note (AWS): the gateway needs `source_dest_check = false` on `aws_network_interface.gateway` (`terraform/site/servers.tf`, ~line 74) or the local site cannot reach the cloud at all — it must NOT also be set on `aws_instance.gateway` (that conflicts with the ENI attachment and breaks `apply`/`destroy`). If a rebuilt gateway still can't be reached from the local site, disable it live as a fallback: `aws ec2 modify-network-interface-attribute --network-interface-id <eni> --no-source-dest-check --profile aws-toolkit --region eu-north-1`. The app's port-8000 rule allows `10.20.1.10/32` (the gateway host), not the gateway security group, so the local site cannot bypass the proxy.

## Sprint 6 complete

The full AFTER state. Flow matrix ([flows.md](flows.md)), pfSense deny-by-default per zone (admin allowed first), AWS security groups reduced to the same flows, SSH only from the ADMIN zone, Suricata IDS on USERS/em1 (alert mode, lean ruleset, forwarded to Wazuh), Wazuh rules for A1–A4 on both the pfSense and the Suricata path, automatic `firewall-drop` on A2, and an importable Wazuh dashboard. Evidence in [results/evidence/sprint6/](../results/evidence/sprint6/); report section 12 filled.

**AFTER segmentation+detection, in one line:** every listed flow works and anything else is refused and logged; the four attacks are detected (A1 100310/100401, A2 100202, A3 100320, A4 100330), A2 brute force is auto-blocked, and 120 legitimate requests trigger no block and no false IDS alert.

Deploy / redeploy the AFTER segmentation and detection (lab up, cloud up, tunnel connected):

```bash
bash local/pfsense/apply.sh                # deny-by-default firewall (pfSense reboots)
cd terraform/site && ../../tools/terraform/terraform.exe apply   # AWS SG lockdown
bash local/scripts/detection.sh            # Wazuh decoders/rules + A2 active response
bash local/scripts/suricata.sh deploy && bash local/scripts/suricata.sh start
bash local/scripts/suricata.sh forward-on && bash local/scripts/suricata.sh persist
bash local/scripts/dashboard.sh            # import the Wazuh attack dashboard (global)
```

## Next: Sprint 7 (evaluation and defence)

Re-run the four attacks 5× each into `results/after.csv`, repeat the performance measurements under the same conditions, produce the comparison charts (attacks blocked, detection time, performance cost), analyse what still gets through, finish the report and slides, record and rehearse the demo, then destroy AWS. Do not change VM memory sizes, or the AFTER performance comparison breaks.

If the tunnel stops during a cloud session: see [cloud-site.md](cloud-site.md#if-the-tunnel-stops).

The full list is in [sprints.md](sprints.md).
