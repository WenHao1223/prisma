"""
routers/deps.py — FastAPI dependency providers (singleton pattern).

Singletons are created once at startup and shared across all requests.
"""
from __future__ import annotations

from functools import lru_cache
from typing import AsyncGenerator

import redis.asyncio as aioredis

from agents import OrchestratorAgent
from config import get_settings
from memory import ConversationMemory

settings = get_settings()

# Module-level singletons
_redis_client: aioredis.Redis | None = None
_orchestrator: OrchestratorAgent | None = None
_memory_store: ConversationMemory | None = None


def get_redis_client() -> aioredis.Redis:
    global _redis_client
    if _redis_client is None:
        _redis_client = aioredis.from_url(
            settings.redis_url,
            encoding="utf-8",
            decode_responses=True,
        )
    return _redis_client


def get_orchestrator() -> OrchestratorAgent:
    global _orchestrator
    if _orchestrator is None:
        _orchestrator = OrchestratorAgent()
    return _orchestrator


def get_memory_store() -> ConversationMemory:
    global _memory_store
    if _memory_store is None:
        _memory_store = ConversationMemory(get_redis_client())
    return _memory_store


async def close_connections() -> None:
    """Called on app shutdown."""
    global _redis_client
    if _redis_client:
        await _redis_client.aclose()
        _redis_client = None
