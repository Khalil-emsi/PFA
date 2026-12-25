# Where we stopped

Savepoint of 25 December 2026, in the middle of Sprint 3. VM snapshots: `savepoint-sprint3`. Git: latest commit on `main`.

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

The rebuild was started a second time: the 22 items were created in 44 seconds and the tunnel reconnected. The session stopped before the app was installed, so the rebuild is only partly proven.

1. Rebuild with the commands above, including `deploy`, and open the app from the client.
2. Run `bash local/scripts/check-cloud-site.sh`. It is written but **has never been run**, so expect to fix details. It covers the encryption capture, the scan of the public address from outside (`tcp-scan.py`), access and isolation.
3. Update `cloud-site.md` and `sprints.md` with the results.

Then Sprint 4: Wazuh and the BEFORE measurements.
