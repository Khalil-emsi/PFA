# Sprint plan

Design: [design.md](design.md). Current position: [resume.md](resume.md)

Seven sprints. One week each is a placeholder until the deadline is known. A sprint is finished only when every "Done when" item has been demonstrated. Write the matching report section during the sprint, while the screenshots and results are fresh.

---

## Sprint 1: Foundations

**Goal:** scope approved, tools ready, PC proven able to run the lab.

- Set aside for now: supervisor's approval ([note-encadrant.md](note-encadrant.md))
- [x] Create the Git repository: `terraform/`, `local/`, `attacks/`, `results/`, `docs/`; ignore secrets, keys and Terraform state
- [x] Keep lab VMs in `X:\PFA\vms` (existing VMs stay where they are)
- [x] Install Terraform
- [x] Create two test VMs and check their speed: results in [environment.md](environment.md)
- [x] Check the AWS plan type and create a budget alert: Free plan, $100 of credits, ends 26 May 2027
- [x] Collect a starting list of sources: [sources.md](sources.md)

**Done when:** two VMs run together smoothly; Terraform can read the AWS project.

**Report:** introduction, problem statement, state of the art.

---

## Sprint 2: Local site

**Goal:** a working three-zone network in the BEFORE state.

- [x] Install pfSense with one WAN and three internal interfaces (users, servers, admin)
- [x] Set up addressing, DHCP and DNS
- [x] Create the client, Kali and server VMs: see [local-site.md](local-site.md)
- [x] Deploy the internal app with Docker Compose, using fake data only
- [x] Allow all traffic between zones (this is the BEFORE state)
- [x] Unplug adapter 1 of every VM so that all traffic goes through pfSense
- [x] Export the pfSense configuration and snapshot every VM

**Done when:** each VM gets an address in the right zone; the client opens the internal app; a snapshot restores correctly.

**Report:** requirements, local architecture, addressing plan.

---

## Sprint 3: Cloud site and tunnel

**Goal:** both sites communicate through an encrypted tunnel.

- [x] Write the Terraform code: VPC, public and private subnets, routes, security groups, two instances: see [cloud-site.md](cloud-site.md)
- [x] Configure the gateway: WireGuard and NAT
- [x] Deploy the web app and PostgreSQL in the private subnet, using fake data only
- [x] Connect pfSense to the gateway with WireGuard
- [x] Allow all traffic arriving through the tunnel (BEFORE state)
- [x] Capture traffic on the WAN side to prove it is encrypted: see the results in [cloud-site.md](cloud-site.md#results)

**Done when:** the client opens the cloud app through the tunnel; the private instance has no public IP; an external scan finds no open TCP port; `terraform destroy` followed by `apply` rebuilds the cloud site.

**Report:** cloud architecture, choice of tunnel.

---

## Sprint 4: Monitoring and BEFORE measurements

**Goal:** record how the unprotected network behaves. These results cannot be recreated later without rolling back, so do not start Sprint 5 without them.

- [x] Decide where Wazuh runs: on this PC, where it copes with 1 CPU, see [environment.md](environment.md)
- [x] Install Wazuh, with an agent on the server: see [local-site.md](local-site.md#wazuh)
- [x] Install agents on both cloud instances: `cloud.sh agents`
- [x] Send pfSense logs to Wazuh
- [x] Synchronise the clocks of all machines, otherwise detection times are meaningless
- [x] Script the four attacks from Kali (`attacks/`):

| ID | Attack | Measured |
|---|---|---|
| A1 | Scan of the servers zone and the cloud | hosts and ports reachable |
| A2 | Brute force on SSH and on the app login | success, attempts before being blocked |
| A3 | Lateral movement with a stolen password: client to server to cloud database | machines reached |
| A4 | Exfiltration of the fake database | volume extracted |

- [x] Rate-limit A2 against the cloud: ~5 attempts/min; the fast version only on the local site
- [x] Run each attack 5 times; record success, detection and time to detection: `results/before.csv`, evidence in `results/evidence/`
- [x] Measure tunnel throughput and latency, and app response time: see [results](../results/README.md)
- [x] Snapshot everything (VM snapshots `before`) and tag the repository `before`

**Done when:** `results/before.csv` is complete and the scripts run without manual changes.

**Report:** threat model, test method, BEFORE results.

---

## Sprint 5: Identity and access

**Goal:** no application opens without a verified identity and the right role.

- [x] Deploy Keycloak with HTTPS, using a lab certificate authority
- [x] Create the roles `employee`, `finance` and `admin`, with test users
- [x] Require MFA (one-time code) and enable brute-force protection
- [x] Put Nginx + oauth2-proxy in front of both apps
- [x] Map roles to applications
- [x] Close direct access to the apps
- [x] Send Keycloak login events to Wazuh

**Done when:** password without MFA is refused; an `employee` is refused the finance app; the apps cannot be reached by bypassing the proxy; failed logins appear in Wazuh.

**Report:** identity management, access matrix, login sequence diagram.

---

## Sprint 6: Segmentation and detection

**Goal:** the full AFTER state.

- [x] List every flow the system needs: source, destination, port, reason
- [x] Allow admin access first, then switch pfSense to deny by default (the other order locks you out)
- [x] Reduce AWS security groups to the same list of flows
- [x] Restrict SSH to keys, from the admin zone only
- [x] Enable Suricata in alert mode, remove false positives, then enable blocking
- [x] Write Wazuh rules for A1 to A4 and an automatic block for A2
- [x] Build the Wazuh dashboard
- [x] Snapshot everything and tag the repository `after`

**Done when:** every listed flow works and any other is refused and logged; normal use for one hour triggers no blocking.

**Report:** segmentation policy, flow matrix, detection rules.

---

## Sprint 7: Evaluation and defence

**Goal:** proven results and a rehearsed demo.

- [x] Re-run the same scripts, 5 times each, into `results/after.csv`
- [x] Repeat the performance measurements under the same conditions (segmentation blocks ICMP/iperf3 by design; legit HTTPS access path measured instead — see rapport §13.1)
- [x] Produce the comparison charts: attacks blocked, detection time, performance cost (`results/evidence/sprint7/charts/`)
- [x] Analyse what still gets through, and why (rapport §13.4)
- [x] Finish the report and slides (report §13 done; slides in `docs/soutenance.pptx` — needs a visual check in PowerPoint)
- [ ] Record a video of the demo as a backup, then rehearse
- [ ] After the defence, destroy the AWS resources

**Done when:** every claim in the conclusion points to a measurement; the demo runs twice in a row without a problem.

**Report:** AFTER results, discussion, limitations, conclusion.

---

## If time runs short

Cut in this order:

1. Suricata blocking (keep alerting)
2. Wazuh automatic response
3. The internal app (keep the cloud app)
4. Performance measurements

Never cut the BEFORE measurements, the tunnel, segmentation, or SSO with MFA: the project rests on them.

## Main risks

| Risk | Prevention |
|---|---|
| Not enough RAM | Close Docker Desktop and browsers; stop Wazuh when it is not needed |
| Unexpected AWS cost | Budget alert; stop or destroy the cloud site after each session |
| Locked out of pfSense | Export the configuration before each rule change |
| Demo fails on the day | Snapshots and backup video |
| Attack leaves the lab | Kali targets only `10.10.0.0/16` and `10.20.0.0/16`; follow the AWS testing rules in [sources.md](sources.md) |
