# Cost and teardown

## Approach

Build locally for $0. Deploy only in short bursts when credit is
available (student/free credit, renewed credit, or a deliberate small
paid session): deploy, capture evidence, tear down the same day.

## Guardrails

- Single resource group (`rg-azure-lab`): teardown is one delete.
- Budget alert set before first deployment (50/80/100% thresholds); on a
  free/student subscription, keep the spending limit on so the
  subscription disables instead of billing.
- `deploy.sh` prints a budget reminder, shows the active subscription,
  runs a what-if preview, and requires typed confirmation.
- `teardown.sh` refuses to delete anything that is not a lab resource
  group and requires typing the group name.
- Avoided on cost: Azure Bastion, paid Defender for Cloud plans, Azure
  Firewall, Application Gateway, public IPs, oversized VMs/disks.
- Smallest viable SKUs: `Standard_B1s` VM, `Standard_LRS` disk, Log
  Analytics pay-as-you-go (30-day retention).

## Expected cost drivers (to confirm on first deployment)

| Resource | Billing shape | Lab control |
| --- | --- | --- |
| VM `Standard_B1s` | Per hour while running | Deallocate/delete at session end; teardown same day |
| Managed OS disk | Per GB-month | Deleted with the VM (`deleteOption: Delete`) |
| Log Analytics | Per GB ingested beyond free allowance | 30-day retention; small metric volume |
| Key Vault | Per operation | Negligible at lab scale |
| VNet, NSGs, NIC (no public IP) | No hourly charge | — |
| Metric alert | Per alert rule | One rule |

Actual figures will be recorded here after the first deployment from Cost
Management, not estimated from memory.

## Deployment / teardown record

| Date | Action | Credit/cost | Notes |
| --- | --- | --- | --- |
| 2026-12-23 | Local build only | $0 | No Azure deployment; credits used up, building locally |

## Teardown checklist

1. Evidence captured and committed (sanitized screenshots, verify output).
2. `./scripts/teardown.sh` and confirm the group is gone:
   `az group exists --name rg-azure-lab` → `false`.
3. Check Cost Management the following day for any residual charges.
4. Log date, actual cost, and anything that did not reproduce in
   `docs/build-log.md` and the table above.
