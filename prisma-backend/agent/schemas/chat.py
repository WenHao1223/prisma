"""
schemas/chat.py — Request / response models matching the Flutter app's models
"""
from __future__ import annotations

from datetime import datetime
from enum import Enum
from typing import Any

from pydantic import BaseModel, Field, field_validator


# ---------------------------------------------------------------------------
# Enums (mirror Flutter's TransactionType / Category)
# ---------------------------------------------------------------------------

class MessageRole(str, Enum):
    user = "user"
    assistant = "assistant"
    system = "system"


class TransactionType(str, Enum):
    income = "income"
    expense = "expense"


class TransactionCategory(str, Enum):
    salary = "salary"
    food = "food"
    transport = "transport"
    entertainment = "entertainment"
    shopping = "shopping"
    utilities = "utilities"
    healthcare = "healthcare"
    education = "education"
    other = "other"


# ---------------------------------------------------------------------------
# Chat models
# ---------------------------------------------------------------------------

class ChatMessage(BaseModel):
    id: str
    role: MessageRole
    content: str
    timestamp: datetime = Field(default_factory=datetime.utcnow)

    model_config = {"from_attributes": True}


class ChatRequest(BaseModel):
    user_id: str = Field(..., description="Unique user identifier")
    message: str = Field(..., min_length=1, max_length=4096)
    # Optional financial context attached by the Flutter app
    financial_context: FinancialContext | None = None

    @field_validator("message")
    @classmethod
    def validate_message_not_blank(cls, value: str) -> str:
        """Reject whitespace-only chat messages."""
        if not value.strip():
            raise ValueError("message must not be blank")
        return value


class ChatResponse(BaseModel):
    message: ChatMessage
    # Sub-agent reasoning trace (stripped in production, useful in debug)
    reasoning_steps: list[str] = []
    # Tools the agent actually invoked
    tools_used: list[str] = []


class ChatHistoryResponse(BaseModel):
    user_id: str
    messages: list[ChatMessage]
    total: int


# ---------------------------------------------------------------------------
# Financial context (sent from Flutter)
# ---------------------------------------------------------------------------

class Transaction(BaseModel):
    id: str
    title: str
    amount: float
    type: TransactionType
    category: TransactionCategory
    date: datetime
    description: str = ""


class FinancialContext(BaseModel):
    total_earnings: float = 0.0
    total_expenses: float = 0.0
    total_debt: float = 0.0
    savings: float = 0.0
    monthly_budget: float = 0.0
    monthly_spending: float = 0.0
    goal_progress: float = 0.0          # 0–100
    goal_description: str = ""
    recent_transactions: list[Transaction] = []


# ---------------------------------------------------------------------------
# Voice / WebSocket
# ---------------------------------------------------------------------------

class VoiceChunk(BaseModel):
    """Binary audio chunk sent over WebSocket — wrapped in JSON envelope."""
    type: str = "audio_chunk"        # "audio_chunk" | "end_of_speech"
    data: str | None = None          # base64-encoded PCM bytes
    sample_rate: int = 16000


class VoiceResponse(BaseModel):
    type: str = "response"           # "response" | "transcript" | "error"
    transcript: str | None = None    # what the user said (from Whisper)
    text: str | None = None          # agent reply text
    audio_b64: str | None = None     # base64 TTS audio
    tools_used: list[str] = []


# ---------------------------------------------------------------------------
# Health
# ---------------------------------------------------------------------------

class HealthResponse(BaseModel):
    status: str
    model: str
    redis: str
    version: str = "1.0.0"
