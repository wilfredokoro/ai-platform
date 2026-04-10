#!/usr/bin/env bash
# Safely destroy all resources. Drains Karpenter nodes first.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

[[ "${1:-}" != "--yes" ]] && {
  read -r -p "Type 'destroy' to confirm teardown: " C
  [[ "$C" != "destroy" ]] && { echo "Aborted."; exit 0; }
}

echo "Step 1/3 — Removing Karpenter NodePools (drains GPU nodes)..."
kubectl delete nodepool --all --ignore-not-found=true
kubectl delete ec2nodeclass --all --ignore-not-found=true
kubectl wait --for=delete nodes -l karpenter.sh/nodepool --timeout=300s 2>/dev/null || true

echo "Step 2/3 — Deleting namespaces..."
for ns in inference argocd monitoring keda karpenter external-secrets; do
  kubectl delete namespace "$ns" --ignore-not-found=true
done

echo "Step 3/3 — Terraform destroy..."
cd terraform/ && terraform destroy -auto-approve

echo "Done. Note: Terraform state S3 bucket and DynamoDB table were NOT deleted."
