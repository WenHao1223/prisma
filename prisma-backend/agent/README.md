# Prisma Agent Application

## How to Start

```bash
uvicorn main:app --host 0.0.0.0 --port 8000 --reload
```

## LangSmith Tracing

Copy `.env.example` to `.env` and set:

```bash
LANGSMITH_TRACING=true
LANGSMITH_API_KEY=your_langsmith_api_key
LANGSMITH_PROJECT=prisma-agent
LANGSMITH_ENDPOINT=https://api.smith.langchain.com
```

Then restart the API. Startup logs should show `LangSmith: enabled (prisma-agent)`.

This app now emits LangSmith traces for:

- `orchestrator_run`
- `memory_agent_summarise`
- `orchestrator_agent_loop`
- `orchestrator_tool_invoke`
