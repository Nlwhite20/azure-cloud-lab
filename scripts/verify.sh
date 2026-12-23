#!/usr/bin/env bash
# Verify the deployed lab matches the intended state.
# Read-only: this script makes no changes in Azure.
# Each check prints PASS or FAIL; the script exits non-zero if any fail.
set -uo pipefail

RESOURCE_GROUP="${LAB_RESOURCE_GROUP:-rg-azure-lab}"
NAME_PREFIX="${LAB_NAME_PREFIX:-azlab}"
FAILURES=0

if ! command -v az >/dev/null 2>&1; then
  echo "ERROR: Azure CLI (az) is not installed." >&2
  exit 1
fi

pass() { echo "PASS: $1"; }
fail() { echo "FAIL: $1"; FAILURES=$((FAILURES + 1)); }

echo "=== Verifying lab in '${RESOURCE_GROUP}' (prefix '${NAME_PREFIX}') ==="

# 1. Resource group exists
if az group show --name "${RESOURCE_GROUP}" >/dev/null 2>&1; then
  pass "resource group ${RESOURCE_GROUP} exists"
else
  fail "resource group ${RESOURCE_GROUP} not found — nothing else can be checked"
  exit 1
fi

# 2. VNet has both subnets
SUBNETS="$(az network vnet subnet list \
  --resource-group "${RESOURCE_GROUP}" \
  --vnet-name "${NAME_PREFIX}-vnet" \
  --query '[].name' --output tsv 2>/dev/null)"
for subnet in snet-workload snet-management; do
  if grep -qx "${subnet}" <<<"${SUBNETS}"; then
    pass "subnet ${subnet} exists"
  else
    fail "subnet ${subnet} missing"
  fi
done

# 3. No NSG allows inbound SSH/RDP from the internet
for nsg in "${NAME_PREFIX}-nsg-workload" "${NAME_PREFIX}-nsg-management"; do
  OPEN_RULES="$(az network nsg rule list \
    --resource-group "${RESOURCE_GROUP}" \
    --nsg-name "${nsg}" \
    --query "[?direction=='Inbound' && access=='Allow' && (sourceAddressPrefix=='Internet' || sourceAddressPrefix=='*') && (destinationPortRange=='22' || destinationPortRange=='3389' || destinationPortRange=='*')].name" \
    --output tsv 2>/dev/null)"
  if [[ -z "${OPEN_RULES}" ]]; then
    pass "${nsg} has no inbound SSH/RDP allow rule from the internet"
  else
    fail "${nsg} exposes management ports to the internet: ${OPEN_RULES}"
  fi
done

# 4. VM exists, has a managed identity, and has no public IP
VM_IDENTITY="$(az vm show \
  --resource-group "${RESOURCE_GROUP}" \
  --name "${NAME_PREFIX}-vm01" \
  --query 'identity.type' --output tsv 2>/dev/null)"
if [[ "${VM_IDENTITY}" == "SystemAssigned" ]]; then
  pass "VM has a system-assigned managed identity"
else
  fail "VM managed identity missing or unexpected: '${VM_IDENTITY}'"
fi

PUBLIC_IPS="$(az vm list-ip-addresses \
  --resource-group "${RESOURCE_GROUP}" \
  --name "${NAME_PREFIX}-vm01" \
  --query '[].virtualMachine.network.publicIpAddresses[].ipAddress' \
  --output tsv 2>/dev/null)"
if [[ -z "${PUBLIC_IPS}" ]]; then
  pass "VM has no public IP address"
else
  fail "VM unexpectedly has a public IP address"
fi

# 5. Key Vault uses the RBAC permission model and denies public network access by default
VAULT_NAME="$(az keyvault list \
  --resource-group "${RESOURCE_GROUP}" \
  --query "[?starts_with(name, '${NAME_PREFIX}-kv-')].name | [0]" \
  --output tsv 2>/dev/null)"
if [[ -n "${VAULT_NAME}" ]]; then
  RBAC="$(az keyvault show --name "${VAULT_NAME}" \
    --query 'properties.enableRbacAuthorization' --output tsv 2>/dev/null)"
  ACL_DEFAULT="$(az keyvault show --name "${VAULT_NAME}" \
    --query 'properties.networkAcls.defaultAction' --output tsv 2>/dev/null)"
  if [[ "${RBAC}" == "true" ]]; then
    pass "Key Vault ${VAULT_NAME} uses RBAC authorization"
  else
    fail "Key Vault ${VAULT_NAME} is not using RBAC authorization"
  fi
  if [[ "${ACL_DEFAULT}" == "Deny" ]]; then
    pass "Key Vault firewall default action is Deny"
  else
    fail "Key Vault firewall default action is '${ACL_DEFAULT}', expected Deny"
  fi
else
  fail "Key Vault not found in ${RESOURCE_GROUP}"
fi

# 6. Log Analytics workspace and CPU alert exist
if az monitor log-analytics workspace show \
  --resource-group "${RESOURCE_GROUP}" \
  --workspace-name "${NAME_PREFIX}-law" >/dev/null 2>&1; then
  pass "Log Analytics workspace ${NAME_PREFIX}-law exists"
else
  fail "Log Analytics workspace ${NAME_PREFIX}-law missing"
fi

if az monitor metrics alert show \
  --resource-group "${RESOURCE_GROUP}" \
  --name "${NAME_PREFIX}-alert-vm-cpu" >/dev/null 2>&1; then
  pass "CPU metric alert ${NAME_PREFIX}-alert-vm-cpu exists"
else
  fail "CPU metric alert ${NAME_PREFIX}-alert-vm-cpu missing"
fi

echo
if [[ "${FAILURES}" -eq 0 ]]; then
  echo "All checks passed."
else
  echo "${FAILURES} check(s) failed."
  exit 1
fi
