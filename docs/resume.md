# Where we stopped

Sprint 4 in progress, 26 December 2026. Last complete sprint: 3, Git tag `sprint3-done`. VM snapshots: `wazuh-ready`.

## State

- **Local site:** complete, shut down. 13 of 13 checks pass.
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

**Close games and the browser before starting the lab**, and keep them closed during measurements.

**Next**

1. Create the AWS site, install the agent on both cloud servers with `local/wazuh/agent.sh`, and check their clocks. On AWS the script is **not tested**.
2. Measure tunnel throughput and latency, and the application's response time.
3. The four attack scripts and the BEFORE results. **Not started.**

The full list is in [sprints.md](sprints.md).
