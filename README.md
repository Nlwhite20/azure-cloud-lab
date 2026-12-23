# Azure Cloud Lab

**Azure networking, identity, compute, and monitoring — built as code, verified with evidence.**

> **Status: built and validated locally; deployment pending credit.**
> The Bicep in this repo compiles and lints clean, and the scripts are
> syntax-checked. Nothing in this repo has been deployed to Azure yet, and
> no claim below should be read as "running in Azure" until the build log
> records a dated deployment with evidence. That honesty is the point:
> verified and assumed are kept separate, as in my other labs.

I'm Nicholas White, a B.S. Cloud and Network Engineering student at Western
Governors University (Microsoft Azure focus), AZ-900 certified with AZ-104
in progress, and 10+ years in NYC government and HIPAA-regulated
operations. This lab exists to back the Azure claims on my resume with
publishable evidence instead of assertions.

## What this lab proves (AZ-104 domain map)

| AZ-104 domain | What is built here | Evidence on deployment |
| --- | --- | --- |
| Manage Azure identities and governance | Key Vault with RBAC permission model; VM system-assigned managed identity granted Key Vault Secrets User; resource tags including a teardown-by date | RBAC assignment list (sanitized), managed-identity secret read test |
| Implement and manage virtual networking | VNet `10.20.0.0/16`, workload + management subnets, NSGs with deny-by-default inbound posture, **no inbound SSH/RDP from the internet** | NSG effective rules, allowed-vs-blocked connectivity tests |
| Deploy and manage Azure compute resources | Small Linux VM (Ubuntu 22.04, `Standard_B1s`) from Bicep, SSH-key-only auth, **no public IP by default**, managed OS disk | Deployment output, VM effective security rules |
| Monitor and maintain Azure resources | Log Analytics workspace, VM diagnostic settings, CPU metric alert with optional email action group | Fired test alert with notification evidence |
| Manage Azure storage | *Planned, not yet built:* storage account with firewall restrictions, lifecycle policy, soft delete | Access-denied test from an untrusted network |

Conditional Access MFA and Microsoft Defender for Cloud Secure Score
remediation are also planned (see `docs/security-findings.md`); they need a
live tenant/subscription session and are **not** claimed as done.

## Architecture summary

```
rg-azure-lab (single resource group — one-action teardown)
└── azlab-vnet 10.20.0.0/16
    ├── snet-workload    10.20.1.0/24   NSG: VNet-inbound only, internet denied
    │   ├── azlab-vm01   Ubuntu 22.04, Standard_B1s, no public IP,
    │   │                SSH-key-only, system-assigned managed identity
    │   └── Key Vault service endpoint
    └── snet-management  10.20.2.0/24   NSG: VNet-inbound only, internet denied

azlab-kv-*   Key Vault (RBAC model, firewall default Deny, workload subnet only)
             └── VM managed identity → Key Vault Secrets User (least privilege)
azlab-law    Log Analytics workspace (30-day retention)
             └── VM metrics via diagnostic settings; CPU > 80% alert rule
```

Design decisions and trade-offs are recorded in
[`docs/architecture.md`](docs/architecture.md).

## What will be verified on deployment

`scripts/verify.sh` asserts, read-only, that the deployed state matches the
design: both subnets exist; neither NSG allows inbound SSH/RDP from the
internet; the VM has a system-assigned managed identity and no public IP;
the Key Vault uses RBAC authorization with firewall default Deny; the Log
Analytics workspace and CPU alert exist. Screenshots (sanitized — no
subscription/tenant IDs, IPs, or personal addresses) go in
`evidence/screenshots/`, and results are logged in `docs/build-log.md`
separating what was verified from what was assumed.

## Cost and teardown approach

This lab is built locally first because I do not want to pay for Azure
right now. When credit is available (student/free credit or a deliberate
short paid burst), the model is: **deploy, capture evidence, tear down the
same day.** Everything lives in one resource group (`rg-azure-lab`), so
`scripts/teardown.sh` deletes every billable resource in one confirmed
action. Paid traps are avoided by design: no Azure Bastion, no paid
Defender plans, no Azure Firewall or Application Gateway, smallest viable
VM size. Budget alerts and actual spend are tracked in
[`docs/cost-and-teardown.md`](docs/cost-and-teardown.md). "Destroy it and
rebuild it from Bicep" is part of the exercise, not an accident.

## How to reproduce

Prerequisites: Azure CLI with the Bicep extension, an Azure subscription
with budget alerts set, and an SSH keypair.

```bash
# 1. Local parameter file (git-ignored — never commit your real values)
cp infra/parameters.example.json infra/parameters.local.json
#    edit parameters.local.json: your SSH *public* key, teardown date,
#    optional alert email

# 2. Validate locally (no Azure cost)
az bicep build --file infra/main.bicep
az bicep lint --file infra/main.bicep

# 3. Deploy (what-if preview + typed confirmation built in)
./scripts/deploy.sh

# 4. Verify the deployed state
./scripts/verify.sh

# 5. Tear everything down when the session ends
./scripts/teardown.sh
```

## Limitations and open risks

- **Not yet deployed.** Local compilation proves the templates are valid
  Bicep; it does not prove Azure will accept every SKU/region combination
  or that runtime behavior matches the design. First deployment may surface
  fixes, which will be logged honestly.
- **No standing admin access path.** With no public IP and no Bastion
  (cost), VM administration during a session needs just-in-time access or
  a temporary, documented NSG rule that is removed afterward.
- **Key Vault purge protection is off** so teardown/rebuild cycles are not
  blocked by name retention. Lab-only trade-off; production vaults should
  enable it. See `docs/risk-register.md`.
- Storage, Conditional Access, and Defender phases are planned, not built.

## AI collaboration and human validation

I use AI assistants in my lab work, as documented across my portfolio.
This repo's initial structure, Bicep modules, scripts, and documentation
were drafted with AI assistance and then reviewed by me; the Bicep was
compiled and linted locally (Bicep CLI 0.50.24) and errors found by the
compiler were fixed before commit. Deployment decisions, cost acceptance,
and every claim marked "verified" remain mine to check against real Azure
output before they are recorded as fact.

## License

MIT — see [`LICENSE`](LICENSE).
