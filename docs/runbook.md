# AI Platform — On-call Runbook

## Alert: HighInferenceLatency (p99 > 2s)
```bash
# Check GPU utilization
kubectl port-forward svc/kube-prometheus-stack-prometheus 9090:9090 -n monitoring &
# Query: DCGM_FI_DEV_GPU_UTIL

# Check KEDA scaling
kubectl describe scaledobject triton-scaler -n inference
```
**Fix:** Check if Karpenter is provisioning a new GPU node (`kubectl get nodes -w`).
If GPU util is low, reduce `max_queue_delay_microseconds` in `model/config.pbtxt`.

## Alert: GPUMemoryPressure (> 90%)
```bash
kubectl top pods -n inference
kubectl logs -l app=triton-server -n inference --tail=50 | grep -i oom
```
**Fix:** Reduce `max_batch_size` in `config.pbtxt` or switch to a larger GPU instance.

## Alert: HighInferenceErrorRate (> 5%)
```bash
kubectl logs -l app=triton-server -n inference --tail=100 | grep -i error
kubectl describe pod -l app=triton-server -n inference
```
**Fix:** Roll back via ArgoCD UI → History → Rollback.

## Alert: TritonPodOOMKilled
```bash
kubectl describe pod -l app=triton-server -n inference | grep -A5 "Last State"
```
**Fix:** Increase `memory` limits in `k8s/inference/02-deployment.yaml`.

## Pod stuck in Pending
```bash
kubectl describe pod <pod-name> -n inference   # check Events section
kubectl logs -n karpenter -l app.kubernetes.io/name=karpenter --tail=30
```
Usually means Karpenter is provisioning a GPU node — wait 2-3 min.

## Useful one-liners
```bash
# Watch pods
watch kubectl get pods -n inference -o wide

# Tail Triton logs
kubectl logs -f -l app=triton-server -n inference

# Port-forward Grafana
kubectl port-forward svc/kube-prometheus-stack-grafana 3000:80 -n monitoring &
# http://localhost:3000  admin / change-me-use-secrets-manager

# Port-forward Triton
kubectl port-forward svc/triton-server 8000:8000 -n inference &
curl http://localhost:8000/v2/health/ready

# Get ArgoCD password
kubectl -n argocd get secret argocd-initial-admin-secret \
  -o jsonpath="{.data.password}" | base64 -d && echo
```
