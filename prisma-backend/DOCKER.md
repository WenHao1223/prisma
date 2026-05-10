# Docker Setup

Two containers are available: **agent** (FastAPI) and **vllm-server** (inference).

## Prerequisites

- Docker + Docker Compose v2
- NVIDIA GPU + [nvidia-container-toolkit](https://docs.nvidia.com/datacenter/cloud-native/container-toolkit/install-guide.html) *(vllm-server only)*

## Environment Files

```bash
cp agent/.env.example agent/.env   # fill in values
# vllm-server/.env is already present — update HF_TOKEN if needed
```

## Running

### Full stack (GPU required)

```bash
docker compose up --build
```

### Agent only (no GPU)

```bash
docker compose up --build redis agent
```

### Individual containers

```bash
# Build & run agent
docker build -t prisma-agent ./agent
docker run -p 8000:8000 --env-file agent/.env prisma-agent

# Build & run vllm-server (GPU required)
docker build -t prisma-vllm ./vllm-server
docker run -p 8080:8080 --gpus all --env-file vllm-server/.env prisma-vllm
```

## Ports

| Container    | Port |
|--------------|------|
| agent        | 8000 |
| vllm-server  | 8080 |
| redis        | 6379 |

## HuggingFace Cache

Model weights are cached in the `hf_cache` Docker volume so they survive container restarts.

## Health Checks

```bash
curl http://localhost:8000/api/v1/health   # agent
curl http://localhost:8080/health          # vllm-server
```

## Troubleshooting

### vllm-server fails to start or agent can't connect

**Symptom**: `httpcore.ConnectError: [Errno -2] Name or service not known` in agent logs

**Check running containers**:
```bash
docker compose ps
```

If `vllm-server` is not listed or shows as "Exited", proceed to the appropriate solution below.

### Option 1: Start vllm-server with GPU (if available)

If you have an NVIDIA GPU and nvidia-container-toolkit installed:

```bash
docker compose up vllm-server
```

The vllm-server requires:
- NVIDIA GPU
- NVIDIA Container Toolkit properly configured
- ~120 seconds to start (check logs: `docker compose logs vllm-server`)

Verify GPU is working:
```bash
docker run --rm --runtime=nvidia nvidia/cuda:12.0.0-runtime-ubuntu22.04 nvidia-smi
```

### Option 2: Run agent only (without GPU / vLLM inference)

For development without GPU, run just the agent and redis:

```bash
docker compose up --build redis agent
```

**Note**: You'll need to configure your agent to either:
- Use an external LLM provider (OpenAI, Hugging Face, etc.) via environment variables
- Handle the missing vllm-server gracefully with fallback logic

Update `agent/.env` with an external LLM provider if needed:
```bash
# Example: Use OpenAI instead of local vLLM
OPENAI_API_KEY=sk-...
VLLM_BASE_URL=https://api.openai.com/v1   # (if using OpenAI compatibility mode)
```

### Option 3: Verify NVIDIA Docker setup

If you're getting GPU errors when starting vllm-server:

```bash
# Check if nvidia-container-toolkit is installed
docker run --rm --runtime=nvidia nvidia/cuda:12.0.0-runtime-ubuntu22.04 nvidia-smi

# Or check with nvidia-docker (older method)
nvidia-docker run --rm nvidia/cuda:12.0.0-runtime-ubuntu22.04 nvidia-smi
```

If both fail, install nvidia-container-toolkit:
- **Ubuntu/Debian**: `https://docs.nvidia.com/datacenter/cloud-native/container-toolkit/install-guide.html`
- **Other systems**: Follow NVIDIA's official guides
