# Build log

Dated entries. Each entry separates what was **verified** from what is
**assumed**, and missing evidence is marked instead of filled in.

## 2026-12-23 — Local build (no deployment)

Context: Azure credits are used up and I do not want to pay for Azure
right now, so the lab is built and validated locally, ready to deploy in
a short burst when credit is available.

Built:
- Repo structure: README, docs (architecture, cost/teardown, security
  findings template, risk register), evidence folder.
- Bicep: `infra/main.bicep` wiring four modules — `network` (VNet, two
  subnets, deny-by-default NSGs), `compute` (Ubuntu 22.04 VM, no public
  IP, SSH-key-only, system-assigned managed identity), `keyvault` (RBAC
  permission model, firewall default Deny, Secrets User grant to the VM
  identity), `monitoring` (Log Analytics, VM diagnostic settings, CPU
  metric alert, optional email action group).
- Scripts: `deploy.sh` (budget reminder, what-if, typed confirmation),
  `verify.sh` (read-only state assertions), `teardown.sh` (guarded
  resource-group delete).
- `infra/parameters.example.json` with sanitized placeholder values only.

Verified locally:
- `bicep build infra/main.bicep` succeeds (Bicep CLI 0.50.24). The first
  compile surfaced real errors — a diagnostic-setting scope type error and
  a missing alert criterion type — which were fixed; the final build and
  `bicep lint` are both clean.
- All three scripts pass `bash -n` syntax checks and are executable.
  (shellcheck was not available in the build environment; noted as a gap.)
- No secrets, subscription/tenant IDs, public IPs, or personal email
  addresses are present in the repo. The example SSH key is an obvious
  placeholder.

Assumed, not verified:
- That Azure will accept every resource/SKU combination in the chosen
  region on first deployment (quota, capacity, and policy can all bite).
- Runtime behavior: NSG effective rules, managed-identity secret access,
  alert firing. All require a live deployment and are listed as pending
  evidence in the README.

Next: deploy in a short burst when credit is available; run `verify.sh`;
capture sanitized screenshots; record Secure Score and findings; tear
down the same day and log actual cost.
