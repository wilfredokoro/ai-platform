#!/usr/bin/env bash
# Full deploy: terraform apply → kubectl config → Karpenter NodePool → k8s manifests
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

GREEN='\033[0;32m'; BLUE='\033[0;34m'; NC='\033[0m'
ok()      { echo -e "${GREEN}  ✓${NC} $1"; }
info()    { echo -e "${BLUE}  →${NC} $1"; }
section() { echo ""; echo -e "${BLUE}━━━ $1 ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"; echo ""; }

[[ ! -f "terraform/terraform.tfvars" ]] && { echo "Run ./scripts/bootstrap.sh first"; exit 1; }

section "1/4 — Terraform apply (~15 min)"
cd terraform/
terraform init -upgrade
terraform validate
terraform plan -out=tfplan
terraform apply tfplan
terraform output -json > ../terraform-outputs.json
ok "Terraform complete"
cd "$ROOT"

section "2/4 — Configure kubectl"
CLUSTER=$(cd terraform && terraform output -raw cluster_name)
REGION=$(cd terraform && terraform output -raw aws_region 2>/dev/null || echo "us-east-1")
aws eks update-kubeconfig --region "$REGION" --name "$CLUSTER"
kubectl wait --for=condition=Ready nodes --all --timeout=300s
ok "kubectl configured — nodes ready"
kubectl get nodes -L node-type

section "3/4 — Karpenter GPU NodePool"
NODE_ROLE=$(cd terraform && terraform output -raw node_role_arn)
sed -e "s|<CLUSTER_NAME>|$CLUSTER|g" \
    -e "s|<NODE_ROLE_ARN>|$NODE_ROLE|g" \
    terraform/karpenter-gpu-nodepool.yaml | kubectl apply -f -
ok "Karpenter NodePool applied"

section "4/4 — Apply Kubernetes manifests"
TRITON_ROLE=$(cd terraform && terraform output -raw irsa_triton_role_arn)
ECR_URL=$(cd terraform && terraform output -raw ecr_repository_url)
MODEL_BUCKET=$(cd terraform && terraform output -raw model_bucket_name)
TMP=$(mktemp -d)
cp -r k8s/* "$TMP/"
find "$TMP" -name "*.yaml" -exec sed -i \
  -e "s|<TRITON_IRSA_ROLE_ARN>|$TRITON_ROLE|g" \
  -e "s|<ECR_URL>|$ECR_URL|g" \
  -e "s|<MODEL_BUCKET>|$MODEL_BUCKET|g" {} \;
kubectl apply -f "$TMP/base/"
kubectl apply -f "$TMP/inference/"
kubectl apply -f "$TMP/monitoring/"
rm -rf "$TMP"
ok "Manifests applied"

echo ""
echo -e "${GREEN}Deployment complete!${NC}"
echo "  kubectl get pods -n inference    # watch Triton"
echo "  ./scripts/validate.sh            # run smoke tests"
