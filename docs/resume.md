# Where we stopped

Sprint 4 in progress, 27 December 2026. Last complete sprint: 3, tag `sprint3-done`. VM snapshots: `wazuh-ready`, `wazuh-ready-2` for `pfa-wazuh`, `containment-ready` for `pfa-pfsense`.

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

## Sprint 4, in progress

**Done**

- Wazuh 4.14.12 runs on this PC, on `pfa-wazuh`: see [local-site.md](local-site.md#wazuh). It receives the logs of the server and of pfSense.
- The machines were made smaller so that all five run together: 8.75 GB instead of 13 GB. Older VM snapshots still have the old sizes.
- Keycloak was tested in advance: it fits on the server.
- `measure-performance.sh` measures latency, throughput and the application's response time. Tried on the local site only; the trial results were deleted because Wazuh and Kali were off.

- Both cloud servers report to Wazuh (`cloud.sh agents`), tested on 27 December 2026. All clocks are synchronised.
- `measure-performance.sh` works on both sites. **No measurement has been kept yet**: the browser was open during the trials.
- The lab is now blocked from every outside private network, wherever this PC is connected (pfSense snapshot `containment-ready`).
- The report is drafted in [rapport.md](rapport.md), except the state of the art and the results.

**Close games and the browser before starting the lab**, and keep them closed during measurements.

**Next**

1. **At home, not elsewhere:** choose cable or Wi-Fi and use the same for the AFTER measurements. Create the site and run the checks.
2. With all five machines running and the browser and games closed, run `bash local/scripts/measure-performance.sh before`, then delete the site.
3. The four attack scripts and the BEFORE results. **Not started.**

The full list is in [sprints.md](sprints.md).
