#!/bin/bash
set -euo pipefail
MODEL_DIR="/models"

[[ -z "${MODEL_BUCKET:-}" ]] && { echo "ERROR: MODEL_BUCKET not set"; exit 1; }

echo "Syncing model weights from s3://${MODEL_BUCKET}/model_repo ..."
aws s3 sync "s3://${MODEL_BUCKET}/model_repo" "${MODEL_DIR}" --only-show-errors

echo "Starting Triton Inference Server..."
exec tritonserver \
  --model-repository="${MODEL_DIR}" \
  --log-verbose=1 \
  --metrics-port=8002 \
  --allow-metrics=true \
  --allow-gpu-metrics=true \
  --http-port=8000 \
  --grpc-port=8001
