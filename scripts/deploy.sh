#!/usr/bin/env bash
# Deploy the Azure cloud lab into a single dedicated resource group.
#
# Safety model:
#   - Refuses to run against any resource group other than the lab group
#     unless explicitly overridden with LAB_RESOURCE_GROUP.
#   - Reminds the operator to confirm budget alerts / spending limit first.
#   - Runs a what-if preview and requires typed confirmation before deploying.
set -euo pipefail

RESOURCE_GROUP="${LAB_RESOURCE_GROUP:-rg-azure-lab}"
LOCATION="${LAB_LOCATION:-eastus}"
PARAMETERS_FILE="${LAB_PARAMETERS_FILE:-infra/parameters.local.json}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"

cd "${REPO_ROOT}"

if ! command -v az >/dev/null 2>&1; then
  echo "ERROR: Azure CLI (az) is not installed." >&2
  exit 1
fi

if [[ ! -f "${PARAMETERS_FILE}" ]]; then
  echo "ERROR: parameter file not found: ${PARAMETERS_FILE}" >&2
  echo "Copy infra/parameters.example.json to ${PARAMETERS_FILE} and fill in" >&2
  echo "your own SSH public key. The local file is git-ignored; never commit it." >&2
  exit 1
fi

echo "=== Azure cloud lab deployment ==="
echo "Resource group : ${RESOURCE_GROUP}"
echo "Location       : ${LOCATION}"
echo "Parameters     : ${PARAMETERS_FILE}"
echo
echo "BUDGET REMINDER: confirm a budget alert (and, on a free/student"
echo "subscription, the spending limit) is in place BEFORE deploying."
echo "This lab is designed for short bursts: deploy, capture evidence,"
echo "then run scripts/teardown.sh the same day."
echo

az account show --query '{subscription:name, user:user.name}' --output table
echo
read -r -p "Is this the correct subscription? Type 'yes' to continue: " confirm_sub
if [[ "${confirm_sub}" != "yes" ]]; then
  echo "Aborted."
  exit 1
fi

echo "Creating resource group (if needed)..."
az group create --name "${RESOURCE_GROUP}" --location "${LOCATION}" \
  --tags project=azure-cloud-lab purpose="AZ-104 lab evidence" >/dev/null

echo "Running what-if preview..."
az deployment group what-if \
  --resource-group "${RESOURCE_GROUP}" \
  --template-file infra/main.bicep \
  --parameters "@${PARAMETERS_FILE}"

echo
read -r -p "Deploy into '${RESOURCE_GROUP}'? Type the resource group name to confirm: " confirm_rg
if [[ "${confirm_rg}" != "${RESOURCE_GROUP}" ]]; then
  echo "Aborted: confirmation did not match '${RESOURCE_GROUP}'."
  exit 1
fi

az deployment group create \
  --resource-group "${RESOURCE_GROUP}" \
  --name "azure-cloud-lab-$(date +%Y%m%d%H%M%S)" \
  --template-file infra/main.bicep \
  --parameters "@${PARAMETERS_FILE}" \
  --query 'properties.outputs' --output json

echo
echo "Deployment complete. Next: scripts/verify.sh, capture evidence,"
echo "then scripts/teardown.sh when the session ends."
