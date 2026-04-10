# AI Inference Platform on EKS

A production-grade AI inference platform serving a text summarization model
on AWS EKS with GPU autoscaling, GitOps deployments, and full observability.

```
Internet → ALB → Triton Inference Server (GPU pods)
                        ↑                    ↓
              ArgoCD (GitOps)        S3 Model Store
                        ↑                    ↓
              GitHub Actions (CI)    Prometheus + Grafana
                        ↑
              Karpenter + KEDA (autoscaling)
```

## Stack

| Layer | Tool |
|---|---|
| Cloud | AWS EKS, Karpenter, GPU Spot (g4dn) |
| Inference | NVIDIA Triton Inference Server |
| Model | facebook/bart-large-cnn (ONNX) |
| IaC | Terraform |
| GitOps | ArgoCD + Argo Rollouts (canary) |
| CI/CD | GitHub Actions |
| Autoscaling | KEDA (pod) + Karpenter (node) |
| Observability | Prometheus, Grafana, DCGM Exporter |
| Security | IRSA, Trivy, External Secrets, NetworkPolicy |

## Repository layout

```
ai-platform/
├── terraform/               # AWS infrastructure (EKS, VPC, IAM, S3, ECR)
├── k8s/
│   ├── base/                # Namespaces
│   ├── inference/           # Triton deployment, service, scaling, rollout
│   ├── monitoring/          # Prometheus alert rules
│   └── argocd/              # ArgoCD Application manifest
├── model/                   # Model export, upload, Dockerfile
├── scripts/                 # bootstrap.sh · deploy.sh · validate.sh · teardown.sh
├── .github/workflows/       # CI build + image tag update
└── docs/                    # Runbook
```

## Quick start

```bash
# 1. Bootstrap (create Terraform remote state)
./scripts/bootstrap.sh

# 2. Deploy infrastructure
./scripts/deploy.sh

# 3. Package and upload model
cd model && pip install -r requirements.txt
python export_model.py && python upload_model.py

# 4. Smoke test
./scripts/validate.sh
```

## GitHub Actions setup

Add these secrets in GitHub → Settings → Secrets → Actions:
- `AWS_GITHUB_ACTIONS_ROLE_ARN` — OIDC role ARN (from `terraform output irsa_github_actions_role_arn`)

## Cost estimate (dev)

~$360/month. Scale GPU nodes to 0 when idle:
`kubectl delete nodepool gpu-inference`
