# Security findings

Status: **template — pending first deployment.** No findings are claimed
until a live session produces them. This file will record Microsoft
Defender for Cloud posture and remediation the same way my other labs
record findings: what was found, what was fixed, what remains open and
why.

## Defender for Cloud (free tier)

| Item | Before | After | Date |
| --- | --- | --- | --- |
| Secure Score | _pending_ | _pending_ | |
| Recommendations open | _pending_ | _pending_ | |

## Findings

| # | Finding | Severity | Status | Evidence |
| --- | --- | --- | --- | --- |
| — | _No findings yet — lab not deployed_ | — | Pending | — |

## Design-time security decisions (already in code)

- NSGs deny internet inbound explicitly; no SSH/RDP allow rules.
- VM has no public IP; password authentication disabled (SSH key only).
- VM managed identity is the only Key Vault data-plane principal
  (Secrets User, vault-scoped). No stored credentials in code.
- Key Vault RBAC permission model; firewall default Deny; workload
  subnet only via service endpoint.
- Alert email is an optional parameter, empty by default; no personal
  address is committed.

## Known accepted risks

See `docs/risk-register.md` — notably Key Vault purge protection off
(lab-only) and the temporary admin-access path during sessions.
