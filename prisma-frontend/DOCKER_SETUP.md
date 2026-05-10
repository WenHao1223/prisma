# Docker Setup & Flutter Configuration

## Backend Services (Docker Compose)

The backend runs in Docker with three services:
- **agent** (FastAPI) — port 8000
- **vllm-server** (inference) — port 8080  
- **redis** (conversation memory) — port 6379

### Prerequisites

- Docker + Docker Compose v2
- NVIDIA GPU + nvidia-container-toolkit *(vllm-server only)*

### Running Containers

```bash
# Full stack (GPU required)
docker compose up --build

# Agent only (no GPU)
docker compose up --build redis agent

# Individual containers
docker build -t prisma-agent ./agent
docker run -p 8000:8000 --env-file agent/.env prisma-agent

docker build -t prisma-vllm ./vllm-server
docker run -p 8080:8080 --gpus all --env-file vllm-server/.env prisma-vllm
```

### Environment Setup

```bash
cp agent/.env.example agent/.env   # fill in values
# vllm-server/.env is already present — update HF_TOKEN if needed
```

### Health Checks

```bash
curl http://localhost:8000/api/v1/health   # agent
curl http://localhost:8080/health          # vllm-server
```

---

## Flutter App Configuration

The Flutter app needs to connect to the backend agent. Configure the connection URL based on your platform and deployment.

### Method 1: Dart Define (Recommended for Development)

Pass the agent URL when running the app:

**Web (localhost)**
```bash
flutter run -d chrome --dart-define=PRISMA_AGENT_HTTP_URL=http://localhost:8000
```

**Android Emulator**
```bash
flutter run --dart-define=PRISMA_AGENT_HTTP_URL=http://10.0.2.2:8000
```

**Android Device (Docker on same network)**
```bash
# First, find your machine's IP on the network
ipconfig getifaddr en0  # macOS/Linux
# or check Network settings on Windows

flutter run --dart-define=PRISMA_AGENT_HTTP_URL=http://<YOUR_IP>:8000
```

**iOS Simulator**
```bash
flutter run -d iPhone --dart-define=PRISMA_AGENT_HTTP_URL=http://localhost:8000
```

**iOS Device (Docker on same network)**
```bash
flutter run --dart-define=PRISMA_AGENT_HTTP_URL=http://<YOUR_IP>:8000
```

### Method 2: Build with Define

Build an APK/AAB with the URL embedded:

**Android**
```bash
flutter build apk --dart-define=PRISMA_AGENT_HTTP_URL=http://10.0.2.2:8000
flutter build appbundle --dart-define=PRISMA_AGENT_HTTP_URL=http://10.0.2.2:8000
```

**iOS**
```bash
flutter build ios --dart-define=PRISMA_AGENT_HTTP_URL=http://localhost:8000
```

**Web**
```bash
flutter build web --dart-define=PRISMA_AGENT_HTTP_URL=http://localhost:8000
```

### Method 3: Environment File (Optional)

If you want to manage `.env` files, add the `flutter_dotenv` package:

```bash
flutter pub add flutter_dotenv
```

Create `.env` in your project root:
```env
PRISMA_AGENT_HTTP_URL=http://localhost:8000
```

Update `main.dart`:
```dart
import 'package:flutter_dotenv/flutter_dotenv.dart';

void main() async {
  await dotenv.load();
  runApp(const MyApp());
}
```

Update `chat_service.dart`:
```dart
import 'package:flutter_dotenv/flutter_dotenv.dart';

Uri get _baseUri {
  // Try environment file first, then String.fromEnvironment
  final configured = dotenv.env['PRISMA_AGENT_HTTP_URL'] ?? 
                     String.fromEnvironment('PRISMA_AGENT_HTTP_URL');
  if (configured.isNotEmpty) {
    return Uri.parse(configured);
  }
  // ... fallback logic
}
```

---

## Quick Reference: Connection URLs

| Scenario | Platform | URL | Command |
|----------|----------|-----|---------|
| Local development | Web | `http://localhost:8000` | `flutter run -d chrome --dart-define=PRISMA_AGENT_HTTP_URL=http://localhost:8000` |
| Docker emulator | Android (emulator) | `http://10.0.2.2:8000` | `flutter run --dart-define=PRISMA_AGENT_HTTP_URL=http://10.0.2.2:8000` |
| Docker same network | Android (device) | `http://<HOST_IP>:8000` | `flutter run --dart-define=PRISMA_AGENT_HTTP_URL=http://<HOST_IP>:8000` |
| Docker same network | iOS (device) | `http://<HOST_IP>:8000` | `flutter run --dart-define=PRISMA_AGENT_HTTP_URL=http://<HOST_IP>:8000` |
| iOS simulator | iOS | `http://localhost:8000` | `flutter run -d iPhone --dart-define=PRISMA_AGENT_HTTP_URL=http://localhost:8000` |

---

## Voice WebSocket Configuration

The voice feature uses WebSocket (ws/wss). The `chat_service.dart` automatically handles the protocol conversion:

```dart
Uri _voiceUri(String userId) {
  final wsScheme = _baseUri.scheme == 'https' ? 'wss' : 'ws';
  return _baseUri.replace(
    scheme: wsScheme,
    path: '/api/v1/voice/$userId',
  );
}
```

- HTTP `http://localhost:8000` → WebSocket `ws://localhost:8000`
- HTTPS `https://example.com` → WebSocket `wss://example.com`

---

## Troubleshooting

### App can't reach agent

1. **Check Docker is running**: `docker ps`
2. **Verify agent is healthy**: `curl http://localhost:8000/api/v1/health`
3. **Check correct platform URL**:
   - Web/iOS simulator: use `localhost`
   - Android emulator: use `10.0.2.2`
   - Device on network: use your machine's IP
4. **For Android**: Ensure `android:usesCleartextTraffic="true"` in `android/app/src/main/AndroidManifest.xml` for HTTP (not HTTPS)

### Voice connection fails

- Verify WebSocket endpoint is accessible: `websocat ws://localhost:8000/api/v1/voice/test-user`
- Check agent logs: `docker compose logs agent`

### Network timeout

- Increase timeout in `chat_service.dart` if needed
- Verify Docker network connectivity: `docker network inspect prisma-chat_default`

