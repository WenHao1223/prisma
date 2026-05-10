"""
routers/chat.py — REST endpoints for text chat.

POST   /api/v1/chat                      → send message, get reply
GET    /api/v1/chat/history/{user_id}    → fetch full history
DELETE /api/v1/chat/history/{user_id}    → clear history
"""
from __future__ import annotations

import uuid
from datetime import datetime, timezone

from fastapi import APIRouter, Depends, HTTPException, status

from agents import OrchestratorAgent
from memory import ConversationMemory, MemoryUnavailableError
from schemas import (
    ChatHistoryResponse,
    ChatMessage,
    ChatRequest,
    ChatResponse,
    MessageRole,
)

from .deps import get_memory_store, get_orchestrator

router = APIRouter(prefix="/api/v1/chat", tags=["chat"])


def _memory_unavailable_http_exc() -> HTTPException:
    return HTTPException(
        status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
        detail=(
            "Conversation memory is unavailable because Redis is not reachable. "
            "Start Redis or update REDIS_URL before retrying."
        ),
    )


# ---------------------------------------------------------------------------
# POST /api/v1/chat
# ---------------------------------------------------------------------------

@router.post("", response_model=ChatResponse, status_code=status.HTTP_200_OK)
async def send_message(
    req: ChatRequest,
    orchestrator: OrchestratorAgent = Depends(get_orchestrator),
    memory: ConversationMemory = Depends(get_memory_store),
) -> ChatResponse:
    """
    Main chat endpoint.  The Flutter app sends the user's message + optional
    financial context.  Returns the assistant reply plus a debug trace.
    """
    try:
        # Load history from Redis
        history = await memory.get_recent(req.user_id, n=30)
    except MemoryUnavailableError as exc:
        raise _memory_unavailable_http_exc() from exc

    # Run the agent
    result = await orchestrator.run(
        user_id=req.user_id,
        user_message=req.message,
        history=history,
        financial_context=req.financial_context,
    )

    try:
        # Persist the exchange
        _, asst_msg = await memory.add_exchange(
            req.user_id, req.message, result["reply"]
        )
    except MemoryUnavailableError as exc:
        raise _memory_unavailable_http_exc() from exc

    return ChatResponse(
        message=asst_msg,
        reasoning_steps=result["reasoning_steps"],
        tools_used=result["tools_used"],
    )


# ---------------------------------------------------------------------------
# GET /api/v1/chat/history/{user_id}
# ---------------------------------------------------------------------------

@router.get(
    "/history/{user_id}",
    response_model=ChatHistoryResponse,
    status_code=status.HTTP_200_OK,
)
async def get_history(
    user_id: str,
    memory: ConversationMemory = Depends(get_memory_store),
) -> ChatHistoryResponse:
    try:
        messages = await memory.get_history(user_id)
    except MemoryUnavailableError as exc:
        raise _memory_unavailable_http_exc() from exc
    return ChatHistoryResponse(
        user_id=user_id,
        messages=messages,
        total=len(messages),
    )


# ---------------------------------------------------------------------------
# DELETE /api/v1/chat/history/{user_id}
# ---------------------------------------------------------------------------

@router.delete(
    "/history/{user_id}",
    status_code=status.HTTP_204_NO_CONTENT,
)
async def clear_history(
    user_id: str,
    memory: ConversationMemory = Depends(get_memory_store),
) -> None:
    try:
        await memory.clear(user_id)
    except MemoryUnavailableError as exc:
        raise _memory_unavailable_http_exc() from exc
