#!/usr/bin/env bash
# health_check.sh — Poll vLLM until it's ready
set -euo pipefail

# Load environment variables from .env if present
if [ -f .env ]; then
  export $(grep -v '^#' .env | xargs)
fi

HOST="${VLLM_HOST:-localhost}"
PORT="${VLLM_PORT:-8080}"
MAX_RETRIES=30
SLEEP=5

echo "Waiting for vLLM at $HOST:$PORT ..."
for i in $(seq 1 $MAX_RETRIES); do
  if curl -sf "http://$HOST:$PORT/health" > /dev/null 2>&1; then
    echo "✅ vLLM is ready!"
    exit 0
  fi
  echo "  [$i/$MAX_RETRIES] Not ready yet, retrying in ${SLEEP}s..."
  sleep $SLEEP
done

echo "❌ vLLM did not become ready in time."
exit 1
