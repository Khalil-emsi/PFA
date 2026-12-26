# Where we stopped

Sprint 4 in progress, 26 December 2026. Last complete sprint: 3, Git tag `sprint3-done`. VM snapshots: `sprint3-done`.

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

## Sprint 4, in progress

`pfa-wazuh` (admin zone, 10.10.30.10, 1 CPU, 5 GB) exists. Its state was saved to disk on 26 December while Wazuh 4.14.12 was being installed: the indexer, manager and Filebeat were installed, and the dashboard was starting for the first time. Wazuh 5.0 was not used because it asks for 4 CPUs and 8 GB.

**Close games and the browser first.** With a game running, the PC fell to 0.2 GB of free memory and 97% CPU. The slow installation is therefore not a fair test of Wazuh on 1 CPU.

1. Resume: `"/c/Program Files/Oracle/VirtualBox/VBoxManage.exe" startvm pfa-wazuh --type headless`, then read `wazuh/install.out` in the VM (`lab-ssh.sh 2213`) and check that the installer finishes.
2. Copy `local/wazuh/manager.sh` to the VM and run it as root (written, **not tested**). It lowers memory use and accepts pfSense logs.
3. Measure memory with all five machines running, and reduce their sizes if needed. If it does not fit, host Wazuh on AWS.
4. Install the agents with `local/wazuh/agent.sh` (written, **not tested**), then send the pfSense logs.

The rest is listed in [sprints.md](sprints.md).
