# Results

| File | Content |
|---|---|
| `performance.csv` | Speed measurements, one line per sample |
| `performance-no-pc-state.csv` | Three earlier runs, **not used**: the processor's state was not recorded, and it changed the local page time from 50 to 25 ms in one of them |

**BEFORE:** use the three runs of 27 December 2026 at 16:42, 16:44 and 16:47. The 16:25 run is marked unusable because the PC was too busy.

The `run` column says UTC but holds the local time shown by this PC.

To compare AFTER fairly: same cable, same place, five machines running, browser and games closed, three runs marked "usable".

## BEFORE, local site — 27 December 2026

Each attack run 5 times from Kali (10.10.10.66). "detected" means Wazuh raised an alert; "collected" counts events archived without an alert.

| Attack | Success | Result | Detected by Wazuh |
|---|---|---|---|
| A1 scan (servers + admin zones) | 5/5 | 4 hosts, 12 open ports | no — collected (~500 events/run), no alert |
| A2 SSH brute force | 5/5 | password found | yes — alert in 2 to 8 s (rules 5760/5763) |
| A2 app login brute force | 5/5 | password found | no — collected (20 events/run), no alert |

A3 (lateral movement to the database) and A4 (exfiltration) target the **cloud** database: the local database is not published on the network, so they need the AWS site.

A measurement trap found here: `detect.sh` runs `sudo` on the Wazuh box, which logs a "sudo to ROOT" alert containing the command — including the search text. The helper now ignores any log line mentioning `/var/ossec/logs/`, so it does not count its own footprint.
