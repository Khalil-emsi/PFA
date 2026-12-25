# Lab environment

Measured on 25 December 2026 with two Debian 13 VMs (1 vCPU, 1 GB RAM each). The VMs were deleted afterwards; `local/scripts/new-vm.ps1` recreates them.

**PC:** Ryzen 5 5600H (6 cores, 12 threads), 20 GB RAM, Windows 11, VirtualBox 7.2.2

| Test | Result |
|---|---|
| VM to VM throughput (3 runs of 5 s) | 851, 891, 875 Mbit/s |
| VM to VM latency (50 pings) | 1.05 ms average, no loss |
| CPU, one VM / both VMs at once | 1587 / about 1326 events/s each (-16%) |
| Disk on `X:`, write / read | 491 / 892 MB/s |

## What it means

- **VirtualBox runs in fallback mode.** Windows' hypervisor is active, so VirtualBox goes through it (`AMD-V is not available` in the VM log). The speeds above are still sufficient, so Windows' security features stay on.
- **Use 1 CPU per VM.** With 2 CPUs, the server VM froze under load, once for 310 seconds. In a 60-second load test (`local/scripts/stability-test.sh`):

  | CPUs | Real time | Freezes |
  |---|---|---|
  | 2 | more than 170 s (stopped) | 1 |
  | 1, server alone | 64 s | 0 |
  | 1, with the client and Kali running | 64 s | 0 |

- **Windows sleeps after 1 hour when plugged in, 10 minutes on battery.** Turn this off before long measurements.
- **pfSense forwards about 23 Mbit/s** between zones (client to server, 3 runs of 5 s: 23.1, 24.0, 23.8; no lost packets). This is a limit of VirtualBox's fallback mode. Adapter types compared:

  | pfSense adapters | Throughput | Retransmissions per run |
  |---|---|---|
  | virtio | about 2 Mbit/s | over 140 |
  | Intel 82540EM (chosen) | about 23 Mbit/s | 0 |

  Turning off Windows' hypervisor would probably raise this, but it also disables Windows security features, WSL and Docker.
- **Performance results are relative.** Compare BEFORE and AFTER on this same PC; do not present them as production figures.
- **RAM is the main constraint.** The full lab needs 13 GB. With pfSense, server, client and Kali running (8 GB assigned), 6.1 GB was still free on 25 December; Wazuh will need 5 GB more. Close the browser, games and Docker before starting it. The full load, with Wazuh, has not been tested yet.

## Tools

Everything is stored in the project folder on `X:` and ignored by Git.

| Item | Location |
|---|---|
| Terraform 1.17.3 | `tools/terraform/terraform.exe` |
| Python environment | `tools/venv/` |
| Debian 13 and Kali 2026.4 base disks | `vms/base/` |
| Lab SSH key (never share it) | `secrets/lab_ed25519` |

```powershell
# Create a VM
.\local\scripts\new-vm.ps1 -Name pfa-server -MemoryMB 3072 -Zone servers -Address 10.10.20.10/24 -SshPort 2203
```

```bash
# Run a command in it, from Git Bash
bash local/scripts/lab-ssh.sh 2203 hostname
```
