# Where we stopped

End of Sprint 3, 25 December 2026. Git tag: `sprint3-done`. VM snapshots: `sprint3-done`.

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
```

At the end of a session:

```bash
bash local/scripts/cloud.sh down
bash local/pfsense/apply.sh                # disables the tunnel
bash local/scripts/lab.sh stop
```

## Next: Sprint 4

Start with Wazuh, which does not need the AWS site: test whether it copes with 1 CPU and about 5 GB of memory on this PC. The rest is listed in [sprints.md](sprints.md).
