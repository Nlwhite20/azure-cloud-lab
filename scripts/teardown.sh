#!/usr/bin/env bash
# Tear down the Azure cloud lab by deleting its dedicated resource group.
# This is the cost safety net: everything the lab creates lives in one
# resource group, so one delete removes all billable resources.
set -euo pipefail

RESOURCE_GROUP="${LAB_RESOURCE_GROUP:-rg-azure-lab}"

if ! command -v az >/dev/null 2>&1; then
  echo "ERROR: Azure CLI (az) is not installed." >&2
  exit 1
fi

if [[ "${RESOURCE_GROUP}" != rg-azure-lab* ]]; then
  echo "ERROR: refusing to delete '${RESOURCE_GROUP}'." >&2
  echo "This script only deletes lab resource groups (rg-azure-lab*)." >&2
  exit 1
fi

echo "=== Azure cloud lab teardown ==="
az account show --query '{subscription:name, user:user.name}' --output table
echo
echo "Resources currently in '${RESOURCE_GROUP}':"
az resource list --resource-group "${RESOURCE_GROUP}" \
  --query '[].{name:name, type:type}' --output table
echo
echo "WARNING: this permanently deletes the entire resource group."
read -r -p "Type the resource group name to confirm deletion: " confirm_rg
if [[ "${confirm_rg}" != "${RESOURCE_GROUP}" ]]; then
  echo "Aborted: confirmation did not match '${RESOURCE_GROUP}'."
  exit 1
fi

az group delete --name "${RESOURCE_GROUP}" --yes

echo "Teardown complete. Record the date and final cost in"
echo "docs/cost-and-teardown.md and docs/build-log.md."
