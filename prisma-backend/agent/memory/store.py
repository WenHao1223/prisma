"""
memory/store.py — Per-user conversation memory backed by Redis.

Each user gets their own key. Messages are stored as JSON lists.
TTL is refreshed on every write so active users never lose context.
"""
from __future__ import annotations

import json
import logging
import uuid
from datetime import datetime, timedelta, timezone
from typing import Any

import redis.asyncio as aioredis
from redis.exceptions import RedisError

from config import get_settings
from schemas import ChatMessage, MessageRole

settings = get_settings()
logger = logging.getLogger(__name__)


class MemoryUnavailableError(RuntimeError):
    """Raised when the backing memory store cannot be reached."""


class ConversationMemory:
    """Async Redis-backed memory store for per-user chat history."""

    def __init__(self, redis_client: aioredis.Redis) -> None:
        self._redis = redis_client
        self._local_store: dict[str, tuple[datetime, list[dict[str, Any]]]] = {}
        self._fallback_logged = False

    # ------------------------------------------------------------------
    # Key helpers
    # ------------------------------------------------------------------

    @staticmethod
    def _key(user_id: str) -> str:
        return f"prisma:memory:{user_id}"

    # ------------------------------------------------------------------
    # Read
    # ------------------------------------------------------------------

    async def get_history(self, user_id: str) -> list[ChatMessage]:
        """Return full conversation history for a user."""
        try:
            raw = await self._safe_get(self._key(user_id))
        except MemoryUnavailableError:
            if settings.memory_fallback_enabled:
                return self._get_local_history(user_id)
            raise
        if not raw:
            return []
        data: list[dict[str, Any]] = json.loads(raw)
        return [ChatMessage(**msg) for msg in data]

    async def get_recent(self, user_id: str, n: int = 20) -> list[ChatMessage]:
        """Return the last *n* messages (most recent)."""
        history = await self.get_history(user_id)
        return history[-n:]

    # ------------------------------------------------------------------
    # Write
    # ------------------------------------------------------------------

    async def add_message(self, user_id: str, message: ChatMessage) -> None:
        """Append a message and refresh TTL."""
        history = await self.get_history(user_id)
        history.append(message)
        try:
            await self._safe_set(
                self._key(user_id),
                json.dumps([m.model_dump(mode="json") for m in history]),
                ex=settings.memory_ttl_seconds,
            )
        except MemoryUnavailableError:
            if settings.memory_fallback_enabled:
                self._set_local_history(user_id, history)
                return
            raise

    async def add_exchange(
        self,
        user_id: str,
        user_text: str,
        assistant_text: str,
    ) -> tuple[ChatMessage, ChatMessage]:
        """Convenience: add a user message + assistant reply atomically."""
        user_msg = ChatMessage(
            id=str(uuid.uuid4()),
            role=MessageRole.user,
            content=user_text,
            timestamp=datetime.now(timezone.utc),
        )
        asst_msg = ChatMessage(
            id=str(uuid.uuid4()),
            role=MessageRole.assistant,
            content=assistant_text,
            timestamp=datetime.now(timezone.utc),
        )
        history = await self.get_history(user_id)
        history.extend([user_msg, asst_msg])
        try:
            await self._safe_set(
                self._key(user_id),
                json.dumps([m.model_dump(mode="json") for m in history]),
                ex=settings.memory_ttl_seconds,
            )
        except MemoryUnavailableError:
            if settings.memory_fallback_enabled:
                self._set_local_history(user_id, history)
            else:
                raise
        return user_msg, asst_msg

    # ------------------------------------------------------------------
    # Clear
    # ------------------------------------------------------------------

    async def clear(self, user_id: str) -> None:
        """Delete all history for a user."""
        try:
            await self._safe_delete(self._key(user_id))
        except MemoryUnavailableError:
            if not settings.memory_fallback_enabled:
                raise
        self._local_store.pop(user_id, None)

    # ------------------------------------------------------------------
    # LangChain-compatible message list
    # ------------------------------------------------------------------

    async def as_langchain_messages(
        self, user_id: str, n: int = 20
    ) -> list[dict[str, str]]:
        """Return messages as LangChain-compatible dicts for prompt building."""
        from langchain_core.messages import HumanMessage, AIMessage

        recent = await self.get_recent(user_id, n)
        lc_messages = []
        for msg in recent:
            if msg.role == MessageRole.user:
                lc_messages.append(HumanMessage(content=msg.content))
            elif msg.role == MessageRole.assistant:
                lc_messages.append(AIMessage(content=msg.content))
        return lc_messages

    async def _safe_get(self, key: str) -> str | None:
        try:
            return await self._redis.get(key)
        except RedisError as exc:
            self._raise_unavailable("read", exc)

    async def _safe_set(self, key: str, value: str, ex: int) -> None:
        try:
            await self._redis.set(key, value, ex=ex)
        except RedisError as exc:
            self._raise_unavailable("write", exc)

    async def _safe_delete(self, key: str) -> None:
        try:
            await self._redis.delete(key)
        except RedisError as exc:
            self._raise_unavailable("delete", exc)

    def _get_local_history(self, user_id: str) -> list[ChatMessage]:
        record = self._local_store.get(user_id)
        if record is None:
            return []

        expires_at, data = record
        if expires_at <= datetime.now(timezone.utc):
            self._local_store.pop(user_id, None)
            return []

        return [ChatMessage(**msg) for msg in data]

    def _set_local_history(self, user_id: str, history: list[ChatMessage]) -> None:
        expires_at = datetime.now(timezone.utc) + timedelta(
            seconds=settings.memory_ttl_seconds
        )
        self._local_store[user_id] = (
            expires_at,
            [msg.model_dump(mode="json") for msg in history],
        )

    def _raise_unavailable(self, operation: str, exc: RedisError) -> None:
        logger.warning("Conversation memory %s failed: %s", operation, exc)
        if settings.memory_fallback_enabled and not self._fallback_logged:
            logger.warning(
                "Redis is unavailable; using process-local memory fallback. "
                "Conversation history will reset when the API process restarts."
            )
            self._fallback_logged = True
        raise MemoryUnavailableError(
            "Conversation memory is unavailable because Redis could not be reached."
        ) from exc
