# Development Quick Start

## Prerequisites

- Flutter 3.11.5+
- Docker + Docker Compose v2
- NVIDIA GPU (optional, for vllm-server)

## Step 1: Start Docker Services

```bash
# Full stack (agent + vllm-server + redis)
docker compose up --build

# Or just agent + redis (no GPU needed)
docker compose up --build redis agent
```

Wait for the services to be healthy:
```bash
curl http://localhost:8000/api/v1/health   # Should return 200
```

## Step 2: Run Flutter App

Choose the command based on your platform:

### Web (Recommended for quick testing)
```bash
flutter run -d chrome --dart-define=PRISMA_AGENT_HTTP_URL=http://localhost:8000
```

### Android Emulator
```bash
# Start Android emulator first
emulator -avd <emulator_name>

# Then run the app
flutter run --dart-define=PRISMA_AGENT_HTTP_URL=http://10.0.2.2:8000
```

### Android Device
```bash
# Find your machine's IP
ipconfig  # Windows: Look for IPv4 Address
ifconfig # macOS/Linux: Look for inet address

# Then run
flutter run --dart-define=PRISMA_AGENT_HTTP_URL=http://<YOUR_IP>:8000
```

### iOS Simulator
```bash
# Make sure at least one simulator is running
open -a Simulator

flutter run -d iPhone --dart-define=PRISMA_AGENT_HTTP_URL=http://localhost:8000
```

### iOS Device
```bash
# Find your machine's IP (see Android Device section above)
flutter run --dart-define=PRISMA_AGENT_HTTP_URL=http://<YOUR_IP>:8000
```

## Environment Variables

Pass `--dart-define` flag with the backend URL:

```bash
flutter run --dart-define=PRISMA_AGENT_HTTP_URL=<URL>
```

Or use the `flutter_dotenv` package (optional):
```bash
flutter pub add flutter_dotenv
```

Create `.env` file:
```env
PRISMA_AGENT_HTTP_URL=http://localhost:8000
```

## Troubleshooting

### "Connection refused" error
- Ensure Docker services are running: `docker compose ps`
- Verify agent is healthy: `curl http://localhost:8000/api/v1/health`
- Check you're using the correct URL for your platform

### Android emulator can't reach localhost
- Use `http://10.0.2.2:8000` instead of `http://localhost:8000`
- This is a special alias in Android emulator that points to the host machine

### Device on network can't reach Docker
- Ensure device is on the same network as your machine
- Use your machine's IP address, not localhost
- Docker needs to bind to `0.0.0.0` (which docker-compose.yml already does)

### Voice connection fails
- Check WebSocket is accessible: `websocat ws://localhost:8000/api/v1/voice/test-user`
- Verify agent logs: `docker compose logs agent`
- Check the URL in `chat_service.dart` is correct

## File Structure Reference

```
lib/
  services/chat_service.dart    # Backend communication
  models/                        # Data models
  screens/                       # UI screens
  providers/                     # State management

android/
  app/src/main/
    AndroidManifest.xml         # Includes network security config
    res/xml/network_security_config.xml  # Allows HTTP for development

DOCKER_SETUP.md                 # Detailed Docker configuration guide
```

## Running Backend Tests

```bash
# Backend health check
curl http://localhost:8000/api/v1/health

# Send test message
curl -X POST http://localhost:8000/api/v1/chat \
  -H "Content-Type: application/json" \
  -d '{
    "user_id": "test-user",
    "message": "Hello, what is financial planning?",
    "user_name": "Test User"
  }'
```

## Common Dart Define Commands

```bash
# Web
flutter run -d chrome --dart-define=PRISMA_AGENT_HTTP_URL=http://localhost:8000

# Android Emulator
flutter run --dart-define=PRISMA_AGENT_HTTP_URL=http://10.0.2.2:8000

# Android Device
flutter run --dart-define=PRISMA_AGENT_HTTP_URL=http://192.168.1.100:8000

# iOS Simulator
flutter run -d iPhone --dart-define=PRISMA_AGENT_HTTP_URL=http://localhost:8000

# iOS Device
flutter run --dart-define=PRISMA_AGENT_HTTP_URL=http://192.168.1.100:8000
```

For more detailed configuration and deployment options, see [DOCKER_SETUP.md](DOCKER_SETUP.md).
