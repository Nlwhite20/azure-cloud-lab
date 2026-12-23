# Architecture

Status: design built and validated locally (Bicep compiles and lints
clean). Not yet deployed; see the README status note.

## Diagram

```
                         ┌─────────────────────────────────────────────┐
                         │  rg-azure-lab (one resource group)          │
                         │                                             │
  Internet ──✗ denied──► │  azlab-vnet 10.20.0.0/16                    │
  (no SSH/RDP rules,     │  ┌──────────────────┐ ┌──────────────────┐  │
   no public IP)         │  │ snet-workload    │ │ snet-management  │  │
                         │  │ 10.20.1.0/24     │ │ 10.20.2.0/24     │  │
                         │  │ NSG: VNet-only   │ │ NSG: VNet-only   │  │
                         │  │                  │ │ (reserved for    │  │
                         │  │ azlab-vm01       │ │  admin/jump      │  │
                         │  │ Ubuntu 22.04     │ │  workloads)      │  │
                         │  │ Standard_B1s     │ └──────────────────┘  │
                         │  │ managed identity │                       │
                         │  └────────┬─────────┘                       │
                         │           │ Key Vault service endpoint      │
                         │  ┌────────▼─────────┐ ┌──────────────────┐  │
                         │  │ azlab-kv-*       │ │ azlab-law        │  │
                         │  │ RBAC model       │ │ Log Analytics    │  │
                         │  │ firewall: Deny   │ │ VM metrics +     │  │
                         │  │ Secrets User →   │ │ CPU alert rule   │  │
                         │  │ VM identity only │ │                  │  │
                         │  └──────────────────┘ └──────────────────┘  │
                         └─────────────────────────────────────────────┘
```

## Design decisions

### One resource group, one-action teardown
Everything deploys into `rg-azure-lab`. Cost control is structural, not
procedural: deleting the group deletes every billable resource. Tags
(`project`, `purpose`, `owner`, `teardownBy`) make the lab identifiable in
cost reports.

### Deny-by-default networking, no public IP
Both NSGs allow only VNet-internal inbound traffic and explicitly deny
internet inbound. There are no SSH/RDP allow rules and the VM NIC has no
public IP. Azure's default rules would deny unsolicited inbound anyway;
the explicit deny documents intent and is assertable by `verify.sh`.
Trade-off: no standing admin path. Sessions will use just-in-time access
or a temporary NSG rule, added and removed within the session and logged
in the build log. Azure Bastion would be the production answer; it is
excluded here on cost.

### Identity over secrets
The VM uses a system-assigned managed identity. The only data-plane grant
in the lab is Key Vault Secrets User on the vault, scoped to the vault
resource — least privilege, no stored credentials in code or parameters.
The vault uses the RBAC permission model rather than access policies, and
its firewall defaults to Deny with only the workload subnet (via service
endpoint) allowed.

### Key Vault purge protection off (lab-only)
Purge protection prevents permanent deletion during the retention window,
which blocks clean teardown/rebuild cycles and name reuse. It is disabled
for this lab and recorded as an accepted risk. Production: enable it.

### Smallest viable SKUs
`Standard_B1s` VM, `Standard_LRS` OS disk, Log Analytics pay-as-you-go
with 30-day retention. The goal is evidence, not performance. VM size is a
parameter, so a deployment burst can change it deliberately.

### Bicep modules mirror AZ-104 domains
`network`, `compute`, `keyvault`, and `monitoring` modules map to the
exam/skill domains the lab evidences, and each can be read and reviewed
independently. `main.bicep` only wires outputs to inputs.

## Planned additions (not built)

- Storage account with firewall restrictions, lifecycle policy, soft
  delete, and an access-denied test.
- Entra ID test users/groups, Conditional Access MFA (report-only first).
- Microsoft Defender for Cloud (free tier) Secure Score before/after
  remediation, recorded in `security-findings.md`.
- Private DNS for one service, with a documented resolution test.
