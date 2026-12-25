# Where we stopped

Savepoint of 25 December 2026, in the middle of Sprint 3. Git tag: `savepoint-sprint3`. VM snapshots: `savepoint-sprint3`.

## State

- **Local site:** complete, shut down.
- **AWS:** site deleted, nothing billable left. Only the budget alert remains.
- **Tunnel:** configured on pfSense, disabled until the cloud site exists again.

## Already proven

- The whole cloud site is created by one command (22 items).
- pfSense and AWS connect: no packet loss, 74 ms of latency.
- The HR application installs on AWS through the tunnel. The client opened it, and its log showed the client's real address (10.10.10.10).

## To resume

From Git Bash, in `X:\PFA`:

```bash
aws login --profile aws-toolkit
bash local/scripts/lab.sh start
bash local/scripts/cloud.sh up          # starts using credits, about $0.04 per hour
bash local/pfsense/apply.sh             # connects the tunnel; pfSense restarts
bash local/scripts/cloud.sh deploy      # installs the app on AWS
```

At the end of a session:

```bash
bash local/scripts/cloud.sh down
bash local/pfsense/apply.sh             # disables the tunnel
bash local/scripts/lab.sh stop
```

## Left to do in Sprint 3

1. Capture traffic on the internet side to prove that it is encrypted.
2. Scan the gateway's public address from outside to prove that no TCP port is open.
3. Rebuild the cloud site with the commands above, to prove that it is repeatable.
4. Write an automated check of the tunnel and cloud site, like `check-local-site.sh`.

Then Sprint 4: Wazuh and the BEFORE measurements.
