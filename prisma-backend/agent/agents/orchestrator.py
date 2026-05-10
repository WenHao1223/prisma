"""
agents/orchestrator.py — Main financial analyst agent.

Flow per request:
  1. MemoryAgent extracts relevant facts from history → injected as context
  2. FinancialContext (from Flutter) is loaded into financial tools
  3. LangChain ReAct agent reasons, calls tools as needed
  4. Response + reasoning trace returned to the API layer
"""
from __future__ import annotations

import json
import logging
import re
import warnings
from typing import Any

from langchain_core._api.deprecation import LangChainPendingDeprecationWarning
warnings.filterwarnings(
    "ignore",
    message=r"The default value of `allowed_objects` will change in a future version\..*",
    category=LangChainPendingDeprecationWarning,
)

from langchain_core.messages import AIMessage, BaseMessage, HumanMessage, SystemMessage
from langchain_openai import ChatOpenAI
from langsmith import traceable
from langsmith.run_helpers import tracing_context

from config import get_settings
from prompts import FINANCIAL_ANALYST_SYSTEM, REASONING_PREAMBLE
from schemas import ChatMessage, FinancialContext
from tools import (
    ALL_TOOLS,
    set_financial_context,
    set_memory_summary,
    set_current_user,
)

from .memory_agent import MemoryAgent

logger = logging.getLogger(__name__)
settings = get_settings()


class OrchestratorAgent:
    """
    Wraps the LangChain ReAct agent with per-request context injection.
    One instance is shared across requests (stateless — state lives in Redis).
    """

    def __init__(self) -> None:
        self._llm = ChatOpenAI(
            base_url=settings.vllm_base_url,
            api_key="not-needed",
            model=settings.model_name,
            temperature=settings.model_temperature,
            max_tokens=settings.model_max_tokens,
        )
        self._memory_agent = MemoryAgent()
        self._tools_by_name = {tool.name: tool for tool in ALL_TOOLS}
        self._tools_prompt = self._build_tools_prompt()

    # ------------------------------------------------------------------
    # Build plain-text tool loop
    # ------------------------------------------------------------------

    def _build_tools_prompt(self) -> str:
        lines = []
        for tool in ALL_TOOLS:
            args = getattr(tool, "args", {}) or {}
            if args:
                arg_list = ", ".join(sorted(args.keys()))
            else:
                arg_list = "no arguments"
            description = " ".join(tool.description.strip().split())
            lines.append(f"- {tool.name} ({arg_list}): {description}")
        return "\n".join(lines)

    # ------------------------------------------------------------------
    # Main entry point
    # ------------------------------------------------------------------

    @traceable(name="orchestrator_run", run_type="chain")
    async def run(
        self,
        user_id: str,
        user_message: str,
        history: list[ChatMessage],
        financial_context: FinancialContext | None,
    ) -> dict[str, Any]:
        """
        Run one turn of the conversation.

        Returns:
            {
                "reply": str,
                "reasoning_steps": list[str],
                "tools_used": list[str],
            }
        """
        with tracing_context(
            tags=["orchestrator", "chat"],
            metadata={
                "user_id": user_id,
                "history_length": len(history),
                "has_financial_context": financial_context is not None,
            },
        ):
            # 1. Prepare tool-level context
            set_current_user(user_id)
            set_financial_context(financial_context)

            # 2. Memory sub-agent — extract relevant facts
            history_text = MemoryAgent.format_history_for_prompt(history)
            memory_summary = await self._memory_agent.summarise(
                user_message, history_text
            )
            set_memory_summary(memory_summary)
            has_financial_context = financial_context is not None

            # 3. Build LangChain message history (last 10 turns)
            lc_history = self._to_lc_messages(history[-20:])

            # 4. Run the agent loop
            try:
                result = await self._run_agent_loop(
                    lc_history,
                    user_message,
                    has_financial_context=has_financial_context,
                )
            except Exception as exc:
                logger.error("Agent execution failed: %s", exc, exc_info=True)
                return {
                    "reply": (
                        "I'm having a bit of trouble right now. "
                        "Could you try again in a moment?"
                    ),
                    "reasoning_steps": [],
                    "tools_used": [],
                }

            return {
                "reply": result["reply"],
                "reasoning_steps": result["reasoning_steps"],
                "tools_used": list(dict.fromkeys(result["tools_used"])),
            }

    # ------------------------------------------------------------------
    # Helpers
    # ------------------------------------------------------------------

    @staticmethod
    def _to_lc_messages(history: list[ChatMessage]) -> list:
        from schemas import MessageRole

        msgs = []
        for msg in history:
            if msg.role == MessageRole.user:
                msgs.append(HumanMessage(content=msg.content))
            elif msg.role == MessageRole.assistant:
                msgs.append(AIMessage(content=msg.content))
        return msgs

    @traceable(name="orchestrator_agent_loop", run_type="chain")
    async def _run_agent_loop(
        self,
        history: list[BaseMessage],
        user_message: str,
        *,
        has_financial_context: bool,
    ) -> dict[str, Any]:
        reasoning_steps: list[str] = []
        tools_used: list[str] = []
        scratchpad: list[str] = []
        messages: list[BaseMessage] = [*history, HumanMessage(content=user_message)]

        for _ in range(max(settings.agent_max_iterations, 1)):
            system_prompt = (
                f"{FINANCIAL_ANALYST_SYSTEM}\n\n"
                f"{REASONING_PREAMBLE}\n\n"
                "Available tools:\n"
                f"{self._tools_prompt}\n\n"
                "You must respond with JSON only.\n"
                "Use one of these formats:\n"
                '{"action":"tool","tool_name":"<tool name>","tool_input":"<string input>","thought":"<brief reason>"}\n'
                '{"action":"final","reply":"<user-facing answer>","thought":"<brief reason>"}\n\n'
                "Rules:\n"
                "- If a tool would help, choose action tool.\n"
                "- tool_input must be a plain string. Use an empty string if the tool takes no arguments.\n"
                "- Do not wrap the JSON in markdown fences.\n"
            )
            if has_financial_context:
                system_prompt += (
                    "- Financial context is available for this request, so finance tools may be used when relevant.\n"
                )
            else:
                system_prompt += (
                    "- No financial context is attached to this request. Do not call finance tools unless the user is explicitly asking for missing-context guidance.\n"
                )
            if scratchpad:
                system_prompt += "\nPrevious tool work:\n" + "\n".join(scratchpad)

            response = await self._llm.ainvoke(
                [SystemMessage(content=system_prompt), *messages]
            )
            content = self._message_text(response)
            decision = self._parse_agent_decision(content)
            thought = decision.get("thought", "").strip()

            if decision.get("action") == "final":
                reply = str(decision.get("reply", "")).strip()
                if reply:
                    if thought:
                        reasoning_steps.append(f"[thought] {thought}")
                    return {
                        "reply": reply,
                        "reasoning_steps": reasoning_steps,
                        "tools_used": tools_used,
                    }

            if decision.get("action") != "tool":
                reasoning_steps.append(f"[parse_error] {content[:200]}")
                break

            tool_name = str(decision.get("tool_name", "")).strip()
            tool_input = decision.get("tool_input", "")
            if not isinstance(tool_input, str):
                tool_input = json.dumps(tool_input, ensure_ascii=True)

            tool = self._tools_by_name.get(tool_name)
            if tool is None:
                observation = f"Unknown tool: {tool_name}"
            else:
                observation = await self._invoke_tool(tool_name, tool_input)
                if not observation.startswith("Tool error from "):
                    tools_used.append(tool_name)

            if thought:
                reasoning_steps.append(f"[thought] {thought}")
            reasoning_steps.append(
                f"[{tool_name}] {tool_input or '<empty>'} -> {observation[:200]}"
            )
            scratchpad.append(
                f"Thought: {thought or 'n/a'}\n"
                f"Action: {tool_name}\n"
                f"Action Input: {tool_input}\n"
                f"Observation: {observation}"
            )
            messages.append(AIMessage(content=content))
            messages.append(HumanMessage(content=f"Tool result:\n{observation}"))

        return {
            "reply": (
                "I'm having a bit of trouble right now. "
                "Could you try again in a moment?"
            ),
            "reasoning_steps": reasoning_steps,
            "tools_used": tools_used,
        }

    @traceable(name="orchestrator_tool_invoke", run_type="tool")
    async def _invoke_tool(self, tool_name: str, tool_input: str) -> str:
        tool = self._tools_by_name.get(tool_name)
        if tool is None:
            return f"Unknown tool: {tool_name}"

        try:
            return str(await tool.ainvoke(tool_input))
        except Exception as exc:
            logger.warning("Tool invocation failed for %s: %s", tool_name, exc)
            return f"Tool error from {tool_name}: {exc}"

    @staticmethod
    def _message_text(message: AIMessage) -> str:
        if isinstance(message.content, str):
            return message.content
        return str(message.content)

    @staticmethod
    def _parse_agent_decision(content: str) -> dict[str, Any]:
        text = content.strip()
        if text.startswith("```"):
            text = re.sub(r"^```(?:json)?\s*", "", text)
            text = re.sub(r"\s*```$", "", text)

        try:
            parsed = json.loads(text)
            if isinstance(parsed, dict):
                return parsed
        except json.JSONDecodeError:
            pass

        match = re.search(r"\{.*\}", text, re.DOTALL)
        if match:
            try:
                parsed = json.loads(match.group(0))
                if isinstance(parsed, dict):
                    return parsed
            except json.JSONDecodeError:
                pass

        # Some local/OpenAI-compatible models ignore the JSON-only instruction
        # and answer directly in plain text. Treat that as a final reply instead
        # of failing the whole turn.
        if text:
            return {"action": "final", "reply": text, "thought": ""}

        return {"action": "error", "raw": content}
