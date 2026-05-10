"""
tests/test_chat.py — Integration tests for the chat API.

These tests mock the vLLM and Redis backends so they run without
a running inference server.
"""
from __future__ import annotations

from datetime import UTC, datetime, timezone
from unittest.mock import AsyncMock, MagicMock, patch

import pytest
from fastapi.testclient import TestClient


# ---------------------------------------------------------------------------
# Fixtures
# ---------------------------------------------------------------------------

@pytest.fixture(scope="module")
def app():
    """Create a fresh app instance for tests."""
    # Patch Redis and vLLM before importing app
    with (
        patch("redis.asyncio.from_url", return_value=_mock_redis()),
        patch("langchain_openai.ChatOpenAI", return_value=_mock_llm()),
    ):
        import sys
        # ensure fresh import
        for mod in list(sys.modules.keys()):
            if "prisma" in mod or mod in ("main", "config", "agents", "memory", "routers", "tools", "prompts", "schemas"):
                sys.modules.pop(mod, None)

        from main import create_app
        return create_app()


@pytest.fixture
def client(app):
    from routers.deps import get_memory_store

    app.dependency_overrides[get_memory_store] = lambda: _mock_memory_store()
    try:
        with TestClient(app) as test_client:
            yield test_client
    finally:
        app.dependency_overrides.clear()


# ---------------------------------------------------------------------------
# Mock helpers
# ---------------------------------------------------------------------------

def _mock_redis():
    redis = AsyncMock()
    _store: dict[str, str] = {}

    async def _get(key):
        return _store.get(key)

    async def _set(key, value, ex=None):
        _store[key] = value

    async def _delete(key):
        _store.pop(key, None)

    async def _ping():
        return True

    redis.get = _get
    redis.set = _set
    redis.delete = _delete
    redis.ping = _ping
    redis.aclose = AsyncMock()
    return redis


def _mock_llm():
    llm = MagicMock()
    response = MagicMock()
    response.content = "Hello! I'm Prisma, your AI financial analyst. How can I help you today?"
    llm.ainvoke = AsyncMock(return_value=response)
    return llm


def _mock_memory_store():
    memory = AsyncMock()
    store: dict[str, list] = {}

    async def _get_history(user_id):
        return list(store.get(user_id, []))

    async def _get_recent(user_id, n=20):
        return list(store.get(user_id, []))[-n:]

    async def _clear(user_id):
        store.pop(user_id, None)

    async def _add_exchange(user_id, user_text, assistant_text):
        from schemas import ChatMessage, MessageRole

        user_msg = ChatMessage(
            id="test-user-msg",
            role=MessageRole.user,
            content=user_text,
            timestamp=datetime.now(timezone.utc),
        )
        asst_msg = ChatMessage(
            id="test-assistant-msg",
            role=MessageRole.assistant,
            content=assistant_text,
            timestamp=datetime.now(timezone.utc),
        )
        history = list(store.get(user_id, []))
        history.extend([user_msg, asst_msg])
        store[user_id] = history
        return user_msg, asst_msg

    memory.get_history = AsyncMock(side_effect=_get_history)
    memory.get_recent = AsyncMock(side_effect=_get_recent)
    memory.clear = AsyncMock(side_effect=_clear)
    memory.add_exchange = AsyncMock(side_effect=_add_exchange)
    return memory


# ---------------------------------------------------------------------------
# Health check
# ---------------------------------------------------------------------------

def test_health_endpoint_returns_200(client):
    """Health endpoint should always return 200 even if backends are degraded."""
    resp = client.get("/api/v1/health")
    assert resp.status_code == 200
    data = resp.json()
    assert "status" in data
    assert "model" in data
    assert "redis" in data


# ---------------------------------------------------------------------------
# Chat
# ---------------------------------------------------------------------------

SAMPLE_FINANCIAL_CONTEXT = {
    "total_earnings": 5800.0,
    "total_expenses": 300.23,
    "total_debt": 2500.0,
    "savings": 3500.0,
    "monthly_budget": 2000.0,
    "monthly_spending": 1450.0,
    "goal_progress": 67.0,
    "goal_description": "Save MYR 5,000 for emergency fund",
    "recent_transactions": [
        {
            "id": "txn_001",
            "title": "Starbucks",
            "amount": 15.0,
            "type": "expense",
            "category": "food",
            "date": "2024-05-01T10:00:00Z",
            "description": "",
        }
    ],
}


def test_chat_returns_assistant_message(client):
    """POST /api/v1/chat should return an assistant ChatMessage."""
    payload = {
        "user_id": "user_test_001",
        "message": "Hello, how are my finances looking?",
        "financial_context": SAMPLE_FINANCIAL_CONTEXT,
    }
    # Mock the orchestrator run so the test is unit-level
    with patch(
        "agents.orchestrator.OrchestratorAgent.run",
        new=AsyncMock(
            return_value={
                "reply": "Your finances look healthy! Balance is MYR 5,499.77.",
                "reasoning_steps": ["[get_financial_summary] → Balance MYR 5,499.77"],
                "tools_used": ["get_financial_summary"],
            }
        ),
    ):
        resp = client.post("/api/v1/chat", json=payload)

    assert resp.status_code == 200
    data = resp.json()
    assert data["message"]["role"] == "assistant"
    assert len(data["message"]["content"]) > 0
    assert isinstance(data["tools_used"], list)


def test_chat_empty_message_rejected(client):
    """Empty messages should be rejected with 422."""
    payload = {"user_id": "user_test_002", "message": "   "}
    resp = client.post("/api/v1/chat", json=payload)
    # pydantic min_length=1 → validation error
    assert resp.status_code == 422


def test_chat_history_initially_empty(client):
    """A new user's history should be empty."""
    with patch(
        "memory.store.ConversationMemory.get_history",
        new=AsyncMock(return_value=[]),
    ):
        resp = client.get("/api/v1/chat/history/brand_new_user")
    assert resp.status_code == 200
    data = resp.json()
    assert data["total"] == 0
    assert data["messages"] == []


def test_chat_history_cleared(client):
    """DELETE /history/{user_id} should return 204."""
    with patch(
        "memory.store.ConversationMemory.clear",
        new=AsyncMock(),
    ):
        resp = client.delete("/api/v1/chat/history/user_to_clear")
    assert resp.status_code == 204


# ---------------------------------------------------------------------------
# Memory store unit tests
# ---------------------------------------------------------------------------

@pytest.mark.asyncio
async def test_memory_store_add_and_retrieve():
    """ConversationMemory.add_exchange should persist both messages."""
    from memory.store import ConversationMemory

    store_data: dict[str, str] = {}

    redis = AsyncMock()
    redis.get = AsyncMock(side_effect=lambda k: store_data.get(k))
    redis.set = AsyncMock(side_effect=lambda k, v, ex=None: store_data.update({k: v}))

    memory = ConversationMemory(redis)
    await memory.add_exchange("u1", "Hi there", "Hello! How can I help?")

    history = await memory.get_history("u1")
    assert len(history) == 2
    assert history[0].role.value == "user"
    assert history[1].role.value == "assistant"
    assert "Hello" in history[1].content


@pytest.mark.asyncio
async def test_memory_store_clear():
    from memory.store import ConversationMemory

    deleted: list[str] = []
    redis = AsyncMock()
    redis.delete = AsyncMock(side_effect=lambda k: deleted.append(k))

    memory = ConversationMemory(redis)
    await memory.clear("u2")
    assert any("u2" in k for k in deleted)


# ---------------------------------------------------------------------------
# Financial tools unit tests
# ---------------------------------------------------------------------------

def test_get_financial_summary_tool():
    """get_financial_summary should return a formatted string."""
    from schemas.chat import FinancialContext, Transaction, TransactionType, TransactionCategory
    from tools.financial import set_financial_context, get_financial_summary

    ctx = FinancialContext(
        total_earnings=5800.0,
        total_expenses=300.0,
        total_debt=2500.0,
        savings=3500.0,
        monthly_budget=2000.0,
        monthly_spending=1450.0,
        goal_progress=67.0,
        goal_description="Emergency fund",
        recent_transactions=[],
    )
    set_financial_context(ctx)
    result = get_financial_summary.invoke("")
    assert "5,500.00" in result or "5500" in result  # balance
    assert "Earnings" in result


def test_analyse_spending_tool():
    """analyse_spending should break down by category."""
    from schemas.chat import (
        FinancialContext, Transaction,
        TransactionType, TransactionCategory,
    )
    from tools.financial import set_financial_context, analyse_spending

    txns = [
        Transaction(
            id="1", title="Coffee", amount=15.0,
            type=TransactionType.expense, category=TransactionCategory.food,
            date=datetime.now(UTC),
        ),
        Transaction(
            id="2", title="Grab", amount=30.0,
            type=TransactionType.expense, category=TransactionCategory.transport,
            date=datetime.now(UTC),
        ),
    ]
    ctx = FinancialContext(recent_transactions=txns)
    set_financial_context(ctx)
    result = analyse_spending.invoke("")
    assert "food" in result.lower() or "Food" in result
    assert "transport" in result.lower() or "Transport" in result


def test_calculate_budget_health_tool():
    from schemas.chat import FinancialContext
    from tools.financial import set_financial_context, calculate_budget_health

    ctx = FinancialContext(
        total_earnings=5000.0,
        total_expenses=1000.0,
        total_debt=500.0,
        savings=1000.0,
        monthly_budget=2000.0,
        monthly_spending=1800.0,
        goal_progress=50.0,
        goal_description="Debt free",
    )
    set_financial_context(ctx)
    result = calculate_budget_health.invoke("")
    assert "Health Score" in result
    assert "Savings Rate" in result
