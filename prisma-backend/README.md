# Prisma Backend — Financial AI Agent

A production-ready backend for the Prisma Flutter app. Built with **LangChain**, **FastAPI**, and **vLLM** serving **Qwen2.5-Coder** (or any OpenAI-compatible model).

## Architecture

```
prisma-backend/
├── agent/                  # LangChain Deep Agent
│   ├── agents/             # Orchestrator + sub-agents
│   ├── prompts/            # System & task prompts
│   ├── tools/              # Agent tools (finance, memory, etc.)
│   ├── memory/             # Conversation memory store
│   └── schemas/            # Pydantic request/response models
├── vllm-server/            # vLLM inference server
│   ├── configs/            # Model configs
│   └── scripts/            # Launch / health scripts
└── tests/                  # Pytest test suite
```

## Features (Feat 1 — Chat with Memory)

- ✅ Stateful multi-turn conversation with per-user memory
- ✅ Financial context awareness (transactions, budget, goals)
- ✅ LangChain agent with sub-agents + reasoning tools
- ✅ Real-time voice call via WebSocket + Whisper STT + TTS
- ✅ vLLM backend serving Qwen2.5-Coder-1.5B-Instruct (free, open-source)
- ✅ Flutter-ready REST + WebSocket API

## Quick Start

### Docker (recommended)

See [DOCKER.md](./DOCKER.md) for full Docker setup and troubleshooting.

```bash
cp agent/.env.example agent/.env
docker compose up --build          # full stack (GPU required)
docker compose up --build redis agent  # agent only (no GPU)
```

**Troubleshooting**: If vllm-server fails to start or agent can't connect, see the [Troubleshooting](./DOCKER.md#troubleshooting) section in DOCKER.md.

### Local

#### 1. Start vLLM server

```bash
cd vllm-server
pip install -r requirements.txt
bash scripts/start_vllm.sh
```

#### 2. Start Agent API

```bash
cd agent
pip install -r requirements.txt
cp .env.example .env   # fill in your values
uvicorn main:app --host 0.0.0.0 --port 8000 --reload
```

#### 3. Test

```bash
cd tests
pytest -v
```

## API Endpoints

| Method | Path | Description |
|--------|------|-------------|
| POST | `/api/v1/chat` | Send a text message |
| GET | `/api/v1/chat/history/{user_id}` | Fetch conversation history |
| DELETE | `/api/v1/chat/history/{user_id}` | Clear history |
| WS | `/api/v1/voice/{user_id}` | Real-time voice call |
| GET | `/api/v1/health` | Health check |

## Environment Variables

See `agent/.env.example` for all variables.

Key ones:
- `VLLM_BASE_URL` — vLLM server URL (default `http://localhost:8080/v1`)
- `MODEL_NAME` — Model name served by vLLM
- `REDIS_URL` — Redis for memory persistence
