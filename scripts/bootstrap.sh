#!/usr/bin/env bash
# Check tools, create Terraform remote state bucket + DynamoDB lock table.
set -euo pipefail
REGION="${AWS_REGION:-us-east-1}"
STATE_BUCKET="ai-platform-terraform-state"
LOCK_TABLE="ai-platform-terraform-locks"
GREEN='\033[0;32m'; RED='\033[0;31m'; YELLOW='\033[1;33m'; BLUE='\033[0;34m'; NC='\033[0m'
ok()   { echo -e "${GREEN}  ✓${NC} $1"; }
info() { echo -e "${BLUE}  →${NC} $1"; }
warn() { echo -e "${YELLOW}  !${NC} $1"; }
fail() { echo -e "${RED}  ✗${NC} $1"; exit 1; }

echo ""
echo "Checking tools..."
for tool in aws terraform kubectl helm; do
  command -v "$tool" &>/dev/null && ok "$tool" || fail "$tool not found"
done

aws sts get-caller-identity &>/dev/null || fail "AWS not configured — run: aws configure"
ok "AWS credentials valid"

echo ""
echo "Setting up Terraform remote state..."

if aws s3api head-bucket --bucket "$STATE_BUCKET" 2>/dev/null; then
  ok "S3 bucket exists: $STATE_BUCKET"
else
  info "Creating $STATE_BUCKET..."
  aws s3 mb "s3://$STATE_BUCKET" --region "$REGION"
  aws s3api put-bucket-versioning --bucket "$STATE_BUCKET"     --versioning-configuration Status=Enabled
  aws s3api put-bucket-encryption --bucket "$STATE_BUCKET"     --server-side-encryption-configuration     '{"Rules":[{"ApplyServerSideEncryptionByDefault":{"SSEAlgorithm":"AES256"}}]}'
  ok "Created: $STATE_BUCKET"
fi

if aws dynamodb describe-table --table-name "$LOCK_TABLE" --region "$REGION" &>/dev/null; then
  ok "DynamoDB table exists: $LOCK_TABLE"
else
  info "Creating $LOCK_TABLE..."
  aws dynamodb create-table     --table-name "$LOCK_TABLE"     --attribute-definitions AttributeName=LockID,AttributeType=S     --key-schema AttributeName=LockID,KeyType=HASH     --billing-mode PAY_PER_REQUEST     --region "$REGION" > /dev/null
  ok "Created: $LOCK_TABLE"
fi

[[ ! -f "terraform/terraform.tfvars" ]] &&   cp terraform/terraform.tfvars.example terraform/terraform.tfvars &&   ok "Created terraform/terraform.tfvars — edit before deploying" ||   ok "terraform.tfvars already exists"

warn "REMINDER: Request GPU quota in AWS Service Quotas if not done:"
warn "  'Running On-Demand G and VT instances' → 8 vCPUs"
warn "  'All G and VT Spot Instance Requests'  → 8 vCPUs"
echo ""
echo "Bootstrap complete. Next: edit terraform/terraform.tfvars then run ./scripts/deploy.sh"
