# Where we stopped

Savepoint of 26 December 2026, in the middle of Sprint 4. Git tag: `savepoint-sprint4`. Last complete sprint: 3, tag `sprint3-done`. VM snapshots: `wazuh-ready`, and `wazuh-ready-2` for `pfa-wazuh`.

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

**Written but not tested**

- `cloud.sh agents`, and the gateway's new host name in Terraform.
- The new version of `check-monitoring.sh`, which also checks the cloud servers when they exist. Its local checks pass.
- `setup.sh` now also installs `iperf3`, which the speed test needs on the cloud server.

**Close games and the browser before starting the lab**, and keep them closed during measurements.

**Next**

1. Sign in to AWS, create the site, run `cloud.sh agents`, then `check-monitoring.sh`, which includes the clocks.
2. With all five machines running and the browser closed, run `bash local/scripts/measure-performance.sh before`, then delete the site.
3. The four attack scripts and the BEFORE results. **Not started.**

The full list is in [sprints.md](sprints.md).
