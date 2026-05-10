"""
agents/memory_agent.py — Sub-agent responsible for extracting relevant
facts from conversation history before the main agent runs.

This keeps the main agent's context window lean — instead of dumping
the full history, we inject a curated summary.
"""
from __future__ import annotations

import json
import logging

from langchain_core.messages import HumanMessage, SystemMessage
from langchain_openai import ChatOpenAI
from langsmith import traceable

from config import get_settings
from prompts import MEMORY_AGENT_SYSTEM

logger = logging.getLogger(__name__)
settings = get_settings()


class MemoryAgent:
    """
    Lightweight sub-agent that reads recent history and extracts the facts
    most relevant to the incoming user query.
    """

    def __init__(self) -> None:
        self._llm = ChatOpenAI(
            base_url=settings.vllm_base_url,
            api_key="not-needed",           # vLLM ignores API key
            model=settings.model_name,
            temperature=0.1,                # low temp for factual extraction
            max_tokens=512,
        )

    @traceable(name="memory_agent_summarise", run_type="chain")
    async def summarise(
        self,
        user_query: str,
        history_text: str,
    ) -> str:
        """
        Given the recent conversation history and the current query,
        return a JSON string of relevant facts.
        """
        if not history_text.strip():
            return "{}"

        prompt = (
            f"Conversation history:\n{history_text}\n\n"
            f"Current user query: {user_query}\n\n"
            "Extract the relevant facts as JSON."
        )

        try:
            response = await self._llm.ainvoke(
                [
                    SystemMessage(content=MEMORY_AGENT_SYSTEM),
                    HumanMessage(content=prompt),
                ]
            )
            return response.content
        except Exception as exc:
            logger.warning("MemoryAgent failed: %s", exc)
            return "{}"

    @staticmethod
    def format_history_for_prompt(
        messages: list,  # list[ChatMessage]
        max_messages: int = 20,
    ) -> str:
        """Convert ChatMessage list to plain text for the memory prompt."""
        recent = messages[-max_messages:]
        lines = []
        for msg in recent:
            role = msg.role.value.upper()
            lines.append(f"[{role}]: {msg.content}")
        return "\n".join(lines)
