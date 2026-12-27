# Local site

## Addressing plan

| Zone | VirtualBox network | Subnet | pfSense address | DHCP range |
|---|---|---|---|---|
| Users | `pfa-users` | 10.10.10.0/24 | 10.10.10.1 | .100 to .199 |
| Servers | `pfa-servers` | 10.10.20.0/24 | 10.10.20.1 | none |
| Admin | `pfa-admin` | 10.10.30.0/24 | 10.10.30.1 | none |

| VM | Zone | Address | RAM | From this PC |
|---|---|---|---|---|
| `pfa-pfsense` | all | first address of each zone | 1.5 GB | https://127.0.0.1:8443, SSH port 2200 |
| `pfa-server` | servers | 10.10.20.10 | 1.5 GB | SSH port 2210 |
| `pfa-client` | users | 10.10.10.10 (DHCP reservation) | 0.75 GB | SSH port 2211 |
| `pfa-kali` | users | 10.10.10.66 (DHCP reservation) | 1 GB | SSH port 2212 |
| `pfa-wazuh` | admin | 10.10.30.10 | 4 GB | SSH port 2213 |

These ports only accept connections from this PC, and they pass through pfSense.

## Daily use

From Git Bash, at the project root:

```bash
bash local/scripts/lab.sh start
bash local/scripts/lab.sh stop
bash local/scripts/check-local-site.sh      # 15 checks of the BEFORE state
bash local/scripts/check-monitoring.sh      # checks that events reach Wazuh (7, or 12 with the cloud site)
bash local/scripts/lab-ssh.sh 2212 'nmap --version'
```

pfSense web login: user `admin`, password in `secrets/pfsense-admin.txt`. The browser warns about the certificate because pfSense signs its own.

## pfSense

Version CE 2.9.2, configured by `local/pfsense/configure.php`. Change the script and run `bash local/pfsense/apply.sh`; it replaces the rules, so changes made only in the web interface are lost.

| Rule | Purpose |
|---|---|
| Block and log every zone to `OUTSIDE_LAB` | **Permanent.** Kali can never reach this PC or the network it is connected to, at home or elsewhere |
| Allow and log everything else | The BEFORE state, replaced in Sprint 6 |
| Allow this PC to pfSense SSH and web interface | Management |

To reinstall from scratch: create the VM with `new-pfsense.ps1`, give the installer's LAN (`em3`) the address 10.10.30.1/24 without DHCP, then from the console enable SSH (option 14), add the lab key to `/root/.ssh/authorized_keys`, run `pfctl -d` and start `apply.sh`. Do not keep the default 192.168.1.1 LAN: it overlaps the home network and breaks DNS.

## Snapshots

| Name | Content |
|---|---|
| `installed` | Server, client and Kali before pfSense |
| `before-local` | Complete local site in the BEFORE state |
| `savepoint-sprint3` | Same, with the cloud tunnel configured on pfSense |

## HR application

A small Flask and PostgreSQL application (`app/`) with 200 fake employees. The same code will be used on the cloud site.

It logs `login_success`, `login_failed` and `export`, with the user and source address, for Wazuh to read. Client addresses are logged correctly through pfSense.

In the BEFORE state, the account `amina` has a deliberately weak password, which also works over SSH.

```bash
# Deploy (from Git Bash, at the project root)
tar -cf - app local/server | bash local/scripts/lab-ssh.sh 2210 'mkdir -p pfa && tar -xf - -C pfa && sudo bash pfa/local/server/setup.sh'

# Test
bash local/scripts/lab-ssh.sh 2210 'cd pfa/local/server && sudo docker compose exec -T app python -m pytest -q -p no:cacheprovider test_app.py'
```

Local passwords are in `local/server/.env`, which Git ignores; `.env.example` lists what it must contain.

## Wazuh

Version 4.14.12, with every component on `pfa-wazuh`. Version 5.0 was not used because it asks for 4 CPUs and 8 GB of RAM.

To open its web page, run this from Git Bash and leave it running, then go to https://127.0.0.1:8444 (user `admin`, password in `secrets/wazuh-passwords.txt`):

```bash
bash local/scripts/lab-ssh.sh 2213 -N -L 8444:127.0.0.1:443
```

| Source | How it arrives |
|---|---|
| `pfa-server`: system, SSH, HR application and database logs | Wazuh agent |
| pfSense: firewall and system logs | syslog, UDP 514 |

In the BEFORE state, Wazuh only collects, with its default rules. Every event is kept in `/var/ossec/logs/archives/`, including those that raise no alert, so the report can show what was recorded but not detected.

The vulnerability scanner is off: this project does not use it, and its database takes 11 GB. While the cloud site does not exist, pfSense logs a `CLOUD_GW ... sendto error` twice per second; this is normal.

To reinstall from scratch:

```powershell
.\local\scripts\new-vm.ps1 -Name pfa-wazuh -MemoryMB 5120 -DiskMB 40960 -Zone admin -Address 10.10.30.10/24 -SshPort 2213
```

Start the VM, then from Git Bash:

```bash
# -i skips the check for 2 CPUs. An error about removing "gawk" at the very end is harmless.
bash local/scripts/lab-ssh.sh 2213 'curl -sO https://packages.wazuh.com/4.14/wazuh-install.sh && sudo bash wazuh-install.sh -a -i'
bash local/scripts/lab-ssh.sh 2213 'cat > manager.sh; sudo bash manager.sh' < local/wazuh/manager.sh
# Shut the VM down, set its memory to 4096 MB in VirtualBox, then connect it to the lab
bash local/scripts/lab.sh lab-mode pfa-wazuh
# With the lab running, install the agent on the server
bash local/scripts/lab-ssh.sh 2210 'cat > agent.sh; sudo bash agent.sh' < local/wazuh/agent.sh
```
