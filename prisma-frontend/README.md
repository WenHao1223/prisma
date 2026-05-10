# Prisma Chat — Flutter App

A financial advisory chatbot powered by FastAPI + LangChain + vLLM with voice support.

## Quick Start

### 1. Start Docker Services

```bash
# Full stack (agent + vllm-server + redis)
docker compose up --build

# Or just agent + redis (no GPU required)
docker compose up --build redis agent
```

### 2. Run Flutter App

**Web (localhost)**
```bash
flutter run -d chrome --dart-define=PRISMA_AGENT_HTTP_URL=http://localhost:8000
```

**Android Emulator**
```bash
flutter run --dart-define=PRISMA_AGENT_HTTP_URL=http://10.0.2.2:8000
```

**iOS Simulator**
```bash
flutter run -d iPhone --dart-define=PRISMA_AGENT_HTTP_URL=http://localhost:8000
```

For detailed configuration and other deployment scenarios, see [DOCKER_SETUP.md](DOCKER_SETUP.md).

## Project Structure

```
lib/
  ├── models/           # Data models (ChatMessage, FinancialSummary, etc.)
  ├── providers/        # State management
  ├── screens/          # UI screens
  ├── services/         # Backend services (ChatService, VoiceService)
  ├── theme/            # App theming
  └── widgets/          # Reusable widgets

agent/                  # FastAPI backend (docker)
vllm-server/           # vLLM inference (docker)
docker-compose.yml     # Local dev stack
```

## Features

- 💬 **Chat Interface** — Real-time financial advice
- 🎙️ **Voice Chat** — Speech-to-text via WebSocket
- 💰 **Financial Context** — Budget, spending, goals, transactions
- 🤖 **AI Agent** — Powered by LangChain + vLLM
- 🐳 **Docker** — Containerized backend with Redis state

## Environment Configuration

The app connects to the backend via `PRISMA_AGENT_HTTP_URL` environment variable.

**Default URLs**:
- Web: `http://localhost:8000`
- Android emulator: `http://10.0.2.2:8000`
- Device/iOS: `http://localhost:8000` (or your machine's IP)

See [DOCKER_SETUP.md](DOCKER_SETUP.md#flutter-app-configuration) for all configuration methods.

## Requirements

### Frontend
- Flutter 3.11.5+
- Dart 3.11.5+

### Backend
- Docker + Docker Compose v2
- NVIDIA GPU (optional, for vllm-server)

## Troubleshooting

- **App can't reach agent**: Check Docker is running, agent is healthy, and you're using the correct URL for your platform
- **Voice connection fails**: Verify WebSocket endpoint is accessible
- **Network timeout**: Check Docker network connectivity

See [DOCKER_SETUP.md](DOCKER_SETUP.md#troubleshooting) for detailed troubleshooting.

## Resources

- [Flutter Docs](https://docs.flutter.dev/)
- [FastAPI Docs](https://fastapi.tiangolo.com/)
- [vLLM Docs](https://docs.vllm.ai/)
- [Docker Compose Docs](https://docs.docker.com/compose/)