# Local site

## Addressing plan

| Zone | VirtualBox network | Subnet | pfSense address | DHCP range |
|---|---|---|---|---|
| Users | `pfa-users` | 10.10.10.0/24 | 10.10.10.1 | .100 to .199 |
| Servers | `pfa-servers` | 10.10.20.0/24 | 10.10.20.1 | none |
| Admin | `pfa-admin` | 10.10.30.0/24 | 10.10.30.1 | none |

| VM | Zone | Address | RAM | SSH during setup |
|---|---|---|---|---|
| `pfa-server` | servers | 10.10.20.10 | 3 GB | 127.0.0.1:2210 |
| `pfa-client` | users | DHCP | 1 GB | 127.0.0.1:2211 |
| `pfa-kali` | users | DHCP | 2 GB | 127.0.0.1:2212 |
| `pfa-wazuh` (Sprint 4) | admin | 10.10.30.10 | 5 GB | to be created |

**Adapter 1 must be unplugged once pfSense works.** It gives each VM direct internet access for installing software. Left connected, it bypasses the firewall and makes the attack results invalid.

## HR application

A small Flask and PostgreSQL application (`app/`) with 200 fake employees. The same code will be used on the cloud site.

It logs `login_success`, `login_failed` and `export`, with the user and source address, for Wazuh to read. Requests sent from the server itself appear as `172.18.0.1`; check that real client addresses are logged once pfSense connects the zones, because the detection rules depend on it.

In the BEFORE state, the account `amina` has a deliberately weak password, which also works over SSH.

```bash
# Deploy (from Git Bash, at the project root)
tar -cf - app local/server | bash local/scripts/lab-ssh.sh 2210 'mkdir -p pfa && tar -xf - -C pfa && sudo bash pfa/local/server/setup.sh'

# Test
bash local/scripts/lab-ssh.sh 2210 'cd pfa/local/server && sudo docker compose exec -T app python -m pytest -q -p no:cacheprovider test_app.py'
```

Local passwords are in `local/server/.env`, which Git ignores; `.env.example` lists what it must contain.
