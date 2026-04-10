#!/usr/bin/env bash
# Post-deploy smoke tests.
set -euo pipefail
GREEN='\033[0;32m'; RED='\033[0;31m'; BLUE='\033[0;34m'; NC='\033[0m'
PASS=0; FAIL=0
pass() { echo -e "${GREEN}  PASS${NC}  $1"; PASS=$((PASS+1)); }
fail() { echo -e "${RED}  FAIL${NC}  $1"; FAIL=$((FAIL+1)); }

echo ""; echo "Running smoke tests..."

# Nodes
[[ $(kubectl get nodes --no-headers | wc -l) -ge 2 ]] && pass "2+ nodes present" || fail "Not enough nodes"
[[ $(kubectl get nodes --no-headers | grep -v " Ready" | wc -l) -eq 0 ]] && pass "All nodes Ready" || fail "Some nodes not Ready"

# Triton pod
kubectl wait --for=condition=Ready pod -l app=triton-server -n inference --timeout=180s 2>/dev/null && \
  pass "Triton pod Ready" || fail "Triton pod not Ready"

# Port-forward and test endpoints
kubectl port-forward svc/triton-server 18000:8000 -n inference &>/dev/null & PF=$!
sleep 4; trap "kill $PF 2>/dev/null||true" EXIT

curl -sf --max-time 5 http://localhost:18000/v2/health/live   | grep -q "live"   && pass "/health/live OK"   || fail "/health/live failed"
curl -sf --max-time 5 http://localhost:18000/v2/health/ready  | grep -q "ready"  && pass "/health/ready OK"  || fail "/health/ready failed"
curl -sf --max-time 5 http://localhost:18000/v2/models/summarizer | grep -q "summarizer" && pass "Model loaded" || fail "Model not loaded"

kill $PF 2>/dev/null || true

echo ""
[[ $FAIL -eq 0 ]] && echo -e "${GREEN}All $PASS tests passed.${NC}" || \
  echo -e "${RED}$FAIL failed / $((PASS+FAIL)) total.${NC}"
[[ $FAIL -eq 0 ]]
