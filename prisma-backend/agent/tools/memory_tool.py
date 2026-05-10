"""
tools/memory_tool.py — LangChain tool that lets the agent explicitly query
the user's long-term memory store.
"""
from __future__ import annotations

from langchain_core.tools import tool

# Injected per-request (set by orchestrator before agent runs)
_memory_summary: str = ""


def set_memory_summary(summary: str) -> None:
    global _memory_summary
    _memory_summary = summary


@tool
def search_memory(query: str) -> str:
    """
    Searches the user's conversation history for facts relevant to the query.
    Use this to recall the user's name, stated goals, preferences, or anything
    they mentioned in previous sessions.
    """
    if not _memory_summary:
        return "No prior memory available for this user."
    return f"Relevant memory context:\n{_memory_summary}"


# ---------------------------------------------------------------------------
# Todo manager — simple in-memory list (replace with DB for production)
# ---------------------------------------------------------------------------

_todo_lists: dict[str, list[str]] = {}
_current_user_id: str = ""


def set_current_user(user_id: str) -> None:
    global _current_user_id
    _current_user_id = user_id


@tool
def todo_manager(action: str) -> str:
    """
    Manages the user's financial to-do list.
    Actions:
      - "list"                     → show all todos
      - "add: <task>"              → add a new task
      - "done: <task_number>"      → mark task N as done
      - "clear"                    → remove all tasks

    Example: "add: Set up emergency fund auto-transfer"
    """
    uid = _current_user_id
    if uid not in _todo_lists:
        _todo_lists[uid] = []

    todos = _todo_lists[uid]
    action = action.strip()

    if action.lower() == "list":
        if not todos:
            return "Your financial to-do list is empty."
        items = "\n".join(f"  {i+1}. {t}" for i, t in enumerate(todos))
        return f"Financial To-Do List:\n{items}"

    if action.lower().startswith("add:"):
        task = action[4:].strip()
        if task:
            todos.append(task)
            return f"✅ Added to your to-do list: '{task}'"
        return "Please provide a task description after 'add:'."

    if action.lower().startswith("done:"):
        try:
            n = int(action[5:].strip()) - 1
            removed = todos.pop(n)
            return f"✅ Completed: '{removed}'"
        except (ValueError, IndexError):
            return "Invalid task number."

    if action.lower() == "clear":
        todos.clear()
        return "To-do list cleared."

    return "Unknown action. Use: list | add: <task> | done: <n> | clear"


MEMORY_TOOLS = [search_memory, todo_manager]
