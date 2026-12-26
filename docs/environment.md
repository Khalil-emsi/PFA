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
- **RAM is the main constraint.** Close games, the browser and Docker before starting the lab. All five machines (8.75 GB assigned) then run together with at least 2.2 GB free. With a game running beside Wazuh alone, the PC fell to 0.2 GB free and 97% CPU.
- **Wazuh runs on this PC with 1 CPU.** Measured on 26 December 2026 with all five machines running and the server loaded for 60 seconds:

  | Measure | Result |
  |---|---|
  | Freezes, on any machine | 0 |
  | Longest pause on the client, Kali and Wazuh | 0.01 s |
  | Real time of the 60-second load | 63 s |
  | Memory used by Wazuh | 2.3 GB of 4 GB |
  | Time for Wazuh to start | about 3 minutes |

- **Keycloak will fit on the server in Sprint 5.** In a throwaway test it used 543 MB, left about 450 MB available on the server, and took 3 minutes to start the first time. It was tested without any user signing in.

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
