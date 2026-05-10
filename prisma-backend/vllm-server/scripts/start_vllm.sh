#!/usr/bin/env bash
# ============================================================
# start_vllm.sh — Launch vLLM OpenAI-compatible server
# Usage: bash scripts/start_vllm.sh [--model MODEL_NAME]
# ============================================================
set -euo pipefail

# Resolve paths relative to this script so .env is found even when invoked
# outside the repository root.
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
ENV_FILE="${VLLM_ENV_FILE:-$REPO_ROOT/.env}"
IS_WSL=0
if grep -qi microsoft /proc/version 2>/dev/null; then
  IS_WSL=1
fi

# Load environment variables from .env if present (strip CR to handle CRLF)
if [ -f "$ENV_FILE" ]; then
  while IFS= read -r line || [[ -n "$line" ]]; do
    # Strip trailing CR (Windows CRLF) and skip empty/comment lines
    line="${line%$'\r'}"
    case "$line" in
      ''|\#*) continue ;;
    esac
    # Split on first '=' into key and val
    key="${line%%=*}"
    val="${line#*=}"
    # Trim whitespace from key and val
    key="${key#${key%%[![:space:]]*}}"
    key="${key%${key##*[![:space:]]}}"
    val="${val#${val%%[![:space:]]*}}"
    val="${val%${val##*[![:space:]]}}"
    # Keep config variables in the current shell, but only export non-vLLM
    # values (for example HF_TOKEN) to child processes.
    printf -v "$key" '%s' "$val"
    if [[ "$key" != VLLM_* ]]; then
      export "$key"
    fi
  done < "$ENV_FILE"
fi

# Defaults (override via env or CLI args)
MODEL="${VLLM_MODEL:-Qwen/Qwen2.5-Coder-32B-Instruct}"
HOST="${VLLM_HOST:-0.0.0.0}"
PORT="${VLLM_PORT:-8080}"
TENSOR_PARALLEL="${VLLM_TP:-1}"
DEFAULT_MAX_LEN="32768"
DEFAULT_ENFORCE_EAGER="0"
if [[ "$IS_WSL" == "1" ]]; then
  DEFAULT_MAX_LEN="8192"
  DEFAULT_ENFORCE_EAGER="1"
fi
MAX_MODEL_LEN="${VLLM_MAX_LEN:-$DEFAULT_MAX_LEN}"
GPU_UTIL="${VLLM_GPU_UTIL:-0.90}"
ENFORCE_EAGER="${VLLM_ENFORCE_EAGER:-$DEFAULT_ENFORCE_EAGER}"
QUANTIZATION="${VLLM_QUANTIZATION:-}"
PYTORCH_CUDA_ALLOC_CONF="${PYTORCH_CUDA_ALLOC_CONF:-expandable_segments:True}"
export PYTORCH_CUDA_ALLOC_CONF

# Parse CLI overrides
while [[ $# -gt 0 ]]; do
  case $1 in
    --model) MODEL="$2"; shift 2 ;;
    --port)  PORT="$2";  shift 2 ;;
    --tp)    TENSOR_PARALLEL="$2"; shift 2 ;;
    --max-len) MAX_MODEL_LEN="$2"; shift 2 ;;
    --gpu-util) GPU_UTIL="$2"; shift 2 ;;
    --quantization) QUANTIZATION="$2"; shift 2 ;;
    --eager) ENFORCE_EAGER="1"; shift ;;
    --no-eager) ENFORCE_EAGER="0"; shift ;;
    *) echo "Unknown arg: $1"; exit 1 ;;
  esac
done

echo "================================================"
echo "  Starting vLLM server"
echo "  Model: $MODEL"
echo "  Host:  $HOST:$PORT"
echo "  TP:    $TENSOR_PARALLEL"
echo "  Max:   $MAX_MODEL_LEN"
echo "  GPU:   $GPU_UTIL"
echo "  Eager: $ENFORCE_EAGER"
echo "  Quant: ${QUANTIZATION:-none}"
echo "  Env:   $ENV_FILE"
echo "================================================"

CMD=(
  python -m vllm.entrypoints.openai.api_server
  --model "$MODEL"
  --host "$HOST"
  --port "$PORT"
  --tensor-parallel-size "$TENSOR_PARALLEL"
  --max-model-len "$MAX_MODEL_LEN"
  --gpu-memory-utilization "$GPU_UTIL"
  --trust-remote-code
  --served-model-name "qwen-coder"
  --enable-prefix-caching
  --disable-log-stats
)

if [[ "$ENFORCE_EAGER" == "1" ]]; then
  CMD+=(--enforce-eager)
fi

if [[ -n "$QUANTIZATION" ]]; then
  CMD+=(--quantization "$QUANTIZATION")
fi

"${CMD[@]}"
