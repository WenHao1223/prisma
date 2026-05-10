"""
main.py — FastAPI application factory and entry point.

Run with:
    uvicorn main:app --host 0.0.0.0 --port 8000 --reload
"""
from __future__ import annotations

import logging
import os
import sys
import warnings
from contextlib import asynccontextmanager

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from langchain_core._api.deprecation import LangChainPendingDeprecationWarning

warnings.filterwarnings(
    "ignore",
    message=r"The default value of `allowed_objects` will change in a future version\..*",
    category=LangChainPendingDeprecationWarning,
)

from config import get_settings
from routers import chat_router, health_router, voice_router
from routers.deps import close_connections

# ---------------------------------------------------------------------------
# Logging
# ---------------------------------------------------------------------------

logging.basicConfig(
    stream=sys.stdout,
    level=logging.INFO,
    format="%(asctime)s | %(levelname)-8s | %(name)s | %(message)s",
)
logger = logging.getLogger(__name__)

# ---------------------------------------------------------------------------
# App factory
# ---------------------------------------------------------------------------

settings = get_settings()

if settings.langsmith_tracing:
    os.environ["LANGSMITH_TRACING"] = "true"
if settings.langsmith_api_key:
    os.environ["LANGSMITH_API_KEY"] = settings.langsmith_api_key
if settings.langsmith_project:
    os.environ["LANGSMITH_PROJECT"] = settings.langsmith_project
if settings.langsmith_endpoint:
    os.environ["LANGSMITH_ENDPOINT"] = settings.langsmith_endpoint


@asynccontextmanager
async def lifespan(app: FastAPI):
    logger.info("Prisma Agent starting up")
    logger.info("   vLLM:  %s", settings.vllm_base_url)
    logger.info("   Model: %s", settings.model_name)
    logger.info("   Redis: %s", settings.redis_url)
    logger.info(
        "   LangSmith: %s (%s)",
        "enabled" if settings.langsmith_tracing else "disabled",
        settings.langsmith_project,
    )
    try:
        yield
    finally:
        logger.info("Prisma Agent shutting down")
        await close_connections()


def create_app() -> FastAPI:
    app = FastAPI(
        title="Prisma Financial AI Agent",
        description=(
            "Backend for the Prisma Flutter app. "
            "Provides conversational AI with memory, financial analysis, "
            "and real-time voice call support."
        ),
        version="1.0.0",
        docs_url="/docs",
        redoc_url="/redoc",
        lifespan=lifespan,
    )

    # CORS — allow Flutter app (and localhost for dev)
    app.add_middleware(
        CORSMiddleware,
        allow_origins=settings.cors_origins_list,
        allow_credentials=True,
        allow_methods=["*"],
        allow_headers=["*"],
    )

    # Routers
    app.include_router(health_router)
    app.include_router(chat_router)
    app.include_router(voice_router)

    return app


app = create_app()


# ---------------------------------------------------------------------------
# Dev entry point
# ---------------------------------------------------------------------------

if __name__ == "__main__":
    import uvicorn

    uvicorn.run(
        "main:app",
        host=settings.api_host,
        port=settings.api_port,
        reload=settings.api_debug,
        log_level="info",
    )
