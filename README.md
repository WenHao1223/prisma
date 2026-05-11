# Prisma

Prisma is a financial advisory chatbot platform with two parts:

- `prisma-backend` - a FastAPI + LangChain agent stack with memory, voice chat, and a vLLM inference server
- `prisma-frontend` - a Flutter app that connects to the backend for chat and voice interactions

## What It Does

- Multi-turn chat with per-user memory
- Financial context for budgets, spending, goals, and transactions
- Real-time voice chat over WebSocket
- Local model serving through vLLM
- Cross-platform Flutter client for web, Android, iOS, and desktop

## System Architecture

![Prisma System Architecture](design/prisma-sys-architecture.drawio.png)

## Product Vision

Prisma is being shaped as a context-aware financial coach. It has 2 main functionalities, (1) a career and income growth companion, and (2) a finance app that build healthy spending/saving habits. The goal is to move beyond a basic chatbot and turn AI into a proactive layer that helps users save, earn, and spend with more intention.

### Context-Aware AI Consultant

- Replace a separate chat tab with a floating AI action button or contextual overlay.
- Show memory chips above the input, such as goal reminders and due-date warnings.
- Surface proactive speech bubbles on the home screen with personalized nudges.
- Adapt tone based on user state, for example supportive in debt recovery mode and celebratory in saving mode.

### Career & Income Pathfinding

- Add a Growth tab for CV upload and job or internship matching.
- Show skill-fit visualization with a radar chart for internships and freelance opportunities.
- Tie every suggestion to a financial impact forecast, such as how long an internship covers repayments.
- Suggest certifications and upskilling paths when income is too low for the user’s goals.

### Smart Friction & Emotional Feedback

- Trigger a pre-transaction intervention screen for transfers or QR payments above a configurable threshold.
- Use a reflection slider that explains how a purchase affects goals before the user can proceed.
- Apply cold, serious feedback for overspending and warm, celebratory feedback for goal achievement.
- Add streaks, confetti, and other habit-building cues when users stay under budget.

### Financial Command Center

- Center the dashboard around a resilience score based on debt-to-income ratio and emergency savings.
- Replace raw debt numbers with a progress bar toward freedom.
- Add an AI strictness toggle with chill and savage modes for reminder intensity.

## Business Sustainability

### Ethical Data Monetization

- Users choose to either allow or deny Prisma to collect their data for monetization purposes.
- Through data mining, discover behavioral trends instead of exposing individual identities.
- Provide anonymized financial health reporting for banks and merchants.
- Transparent policy: users can see what is shared and opt in, with a reward in return.

### Smart Nudge Marketplace

- Suggest partner merchants that offers a lower cost when the AI detects a likely overspend.
- E.g. when user spends RM35 to buy KFC, AI suggests another merchant which sells fried chicken which offers a lower price and aligned with user's financial goals.
- Turn merchant promotions into financial interventions rather than annoying generic ads.
- This pop up window will be shown when users scan a QR code or start a payment flow.
- Ensuring lowest friction for users to purchase from partner merchants.

### Tiered AI Subscription

- Keep a free tier for basic tracking and weekly summaries.
- Reserve proactive interventions, resume optimization, and more considerate planning for a premium tier.
- Use a subscription comparison screen that make the paid tier lucrative.

## Behavior Ideas

| Feature | Behavioral Hook | Figma Implementation Tip |
|---|---|---|
| AI Consultant | Contextual Memory | Use "Typewriter" overlays to simulate real-time thinking. |
| Job Suggester | Loss Aversion | Show "Potential Income Lost" if they don't apply for a match. |
| Friction/Guilt | Cognitive Friction | Use a 3-second countdown before the "Confirm Pay" button activates. |
| Dashboard | Visual Salience | Use a "Financial Weather" metaphor, like Sunny vs. Stormy, for the score. |

## Repository Layout

```text
prisma-backend/
  agent/         FastAPI app, LangChain agents, tools, and memory
  vllm-server/   Model inference server and launch scripts
  tests/         Pytest suite

prisma-frontend/
  lib/           Flutter UI, state, services, and models
  android/ios/   Platform targets
  web/           Web target
```

## Tech Stack

- Backend: FastAPI, LangChain, Redis, Whisper, TTS, vLLM
- Frontend: Flutter, Dart, Provider, WebSocket, HTTP
- Deployment: Docker and Docker Compose

## Quick Start

### 1. Start the backend services

From `prisma-backend`:

```bash
cp agent/.env.example agent/.env
docker compose up --build
```

If you want to run only the agent and Redis without the GPU-backed inference server:

```bash
docker compose up --build redis agent
```

### 2. Run the Flutter app

From `prisma-frontend`, point the app at the backend agent URL for your platform:

```bash
# Web
flutter run -d chrome --dart-define=PRISMA_AGENT_HTTP_URL=http://localhost:8000

# Android emulator
flutter run --dart-define=PRISMA_AGENT_HTTP_URL=http://10.0.2.2:8000

# iOS simulator
flutter run -d iPhone --dart-define=PRISMA_AGENT_HTTP_URL=http://localhost:8000
```

## Ports

- Agent API: `8000`
- vLLM server: `8080`
- Redis: `6379`

## Documentation

- Backend overview and API details: [prisma-backend/README.md](prisma-backend/README.md)
- Docker setup and troubleshooting: [prisma-backend/DOCKER.md](prisma-backend/DOCKER.md)
- Flutter app setup: [prisma-frontend/README.md](prisma-frontend/README.md)
- Flutter and backend connection details: [prisma-frontend/DOCKER_SETUP.md](prisma-frontend/DOCKER_SETUP.md)

## Requirements

- Docker + Docker Compose v2
- Flutter 3.11.5+ and Dart 3.11.5+
- NVIDIA GPU with nvidia-container-toolkit if you want to run the local vLLM server

## Troubleshooting

- If the backend cannot reach vLLM, check that `vllm-server` is running and healthy.
- If the Flutter app cannot reach the agent, verify the `PRISMA_AGENT_HTTP_URL` value for your platform.
- For deeper setup and container guidance, start with the backend and frontend docs linked above.
