# Risk register

Open risks stay open until they are really closed. Status as of
2026-12-23 (local build; not yet deployed).

| # | Risk | Impact | Mitigation | Status |
| --- | --- | --- | --- | --- |
| R1 | Lab resources left running and billing after a session | Unexpected cost on a subscription I do not want to pay for | Single resource group, same-day teardown script, budget alerts, spending limit on free/student credit, `teardownBy` tag | Open — process control; first deployment will test it |
| R2 | Temporary admin access (JIT or session NSG rule) left in place after a session | Standing inbound path to the VM | Rule added/removed within the session and logged; `verify.sh` fails if SSH/RDP is open to the internet | Open — verify script covers detection |
| R3 | Key Vault purge protection disabled | A deleted vault/secret can be permanently purged; weaker recovery posture | Lab-only trade-off for teardown/rebuild cycles; no real secrets stored; production guidance documented | Accepted for lab |
| R4 | Secrets or identifiers committed to the repo (keys, subscription/tenant IDs, IPs, email) | Credential exposure; portfolio credibility damage | `.gitignore` for local parameters/.env/keys; placeholder-only example file; sanitized screenshots; pre-commit review | Open — ongoing discipline |
| R5 | Templates compile locally but fail or behave differently on first Azure deployment | False confidence; resume claims ahead of evidence | README and build log mark deployment as pending; nothing claimed as verified until live evidence exists | Open until first deployment |
| R6 | Free/student credit exhaustion mid-session disables resources | Lost session state/evidence | Capture evidence incrementally; everything rebuildable from Bicep; teardown is the normal end state anyway | Accepted |
| R7 | Alert email parameter filled with a personal address and committed | Personal data in a public repo | Parameter defaults to empty; real values only in git-ignored local parameter file | Mitigated by design |
