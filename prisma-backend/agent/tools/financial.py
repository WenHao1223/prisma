"""
tools/financial.py — LangChain tools for financial analysis.

Each tool is a pure function decorated with @tool. The orchestrator agent
decides which ones to call based on the user query.
"""
from __future__ import annotations

from typing import Any

from langchain_core.tools import tool

from prompts import FINANCIAL_CONTEXT_TEMPLATE
from schemas import FinancialContext


# Module-level context store — injected per-request before agent runs
_current_context: FinancialContext | None = None


def set_financial_context(ctx: FinancialContext | None) -> None:
    global _current_context
    _current_context = ctx


def _ctx() -> FinancialContext | None:
    return _current_context


# ---------------------------------------------------------------------------
# Tool: get_financial_summary
# ---------------------------------------------------------------------------

@tool
def get_financial_summary(_: str = "") -> str:
    """
    Returns the user's current financial snapshot including earnings, expenses,
    debt, savings, budget, and goal progress. Call this when the user asks about
    their financial status, balance, or overview.
    """
    ctx = _ctx()
    if ctx is None:
        return (
            "No financial context is attached to this request yet. "
            "Ask the client to send the latest earnings, expenses, budget, "
            "debt, savings, goal progress, or recent transactions first."
        )
    balance = ctx.total_earnings - ctx.total_expenses
    budget_used_pct = (
        (ctx.monthly_spending / ctx.monthly_budget * 100)
        if ctx.monthly_budget > 0 else 0
    )
    return (
        f"Financial Summary:\n"
        f"  Balance:          MYR {balance:,.2f}\n"
        f"  Total Earnings:   MYR {ctx.total_earnings:,.2f}\n"
        f"  Total Expenses:   MYR {ctx.total_expenses:,.2f}\n"
        f"  Total Debt:       MYR {ctx.total_debt:,.2f}\n"
        f"  Savings:          MYR {ctx.savings:,.2f}\n"
        f"  Monthly Budget:   MYR {ctx.monthly_budget:,.2f}\n"
        f"  Monthly Spending: MYR {ctx.monthly_spending:,.2f} ({budget_used_pct:.1f}% used)\n"
        f"  Goal: {ctx.goal_description} — {ctx.goal_progress:.1f}% complete\n"
    )


# ---------------------------------------------------------------------------
# Tool: analyse_spending
# ---------------------------------------------------------------------------

@tool
def analyse_spending(_: str = "") -> str:
    """
    Analyses the user's recent transactions by category, identifies the top
    spending areas, and flags any unusual expenses. Call this when the user
    asks where their money is going, or wants a spending breakdown.
    """
    ctx = _ctx()
    if ctx is None:
        return (
            "No transaction context is attached to this request yet. "
            "Ask the client to send recent transactions before analysing spending."
        )
    if not ctx.recent_transactions:
        return "No recent transactions available for analysis."

    from collections import defaultdict

    totals: dict[str, float] = defaultdict(float)
    expense_count = 0
    for txn in ctx.recent_transactions:
        if txn.type.value == "expense":
            totals[txn.category.value] += txn.amount
            expense_count += 1

    if not totals:
        return "No expense transactions found in recent history."

    sorted_cats = sorted(totals.items(), key=lambda x: x[1], reverse=True)
    total_spent = sum(totals.values())

    lines = [f"Spending breakdown ({expense_count} transactions):"]
    for cat, amount in sorted_cats:
        pct = amount / total_spent * 100
        lines.append(f"  {cat.capitalize():<16} MYR {amount:>8,.2f}  ({pct:.1f}%)")
    lines.append(f"  {'TOTAL':<16} MYR {total_spent:>8,.2f}")

    # Flag top category
    top_cat, top_amt = sorted_cats[0]
    if top_amt / total_spent > 0.4:
        lines.append(
            f"\n⚠️  '{top_cat}' accounts for over 40% of recent spending."
        )

    return "\n".join(lines)


# ---------------------------------------------------------------------------
# Tool: calculate_budget_health
# ---------------------------------------------------------------------------

@tool
def calculate_budget_health(_: str = "") -> str:
    """
    Calculates budget health score, savings rate, and debt-to-income ratio.
    Call this when the user asks if they are on track, how healthy their
    finances are, or for a budget assessment.
    """
    ctx = _ctx()
    if ctx is None:
        return (
            "No financial context is attached to this request yet. "
            "Ask the client to send income, expenses, debt, savings, and budget "
            "details before calculating budget health."
        )
    income = ctx.total_earnings
    expenses = ctx.total_expenses
    debt = ctx.total_debt
    savings = ctx.savings

    savings_rate = (savings / income * 100) if income > 0 else 0
    debt_to_income = (debt / income * 100) if income > 0 else 0
    budget_remaining = ctx.monthly_budget - ctx.monthly_spending

    # Simple health score (0–100)
    score = 100
    if savings_rate < 10:
        score -= 30
    elif savings_rate < 20:
        score -= 10
    if debt_to_income > 50:
        score -= 30
    elif debt_to_income > 30:
        score -= 15
    if budget_remaining < 0:
        score -= 20

    health_label = (
        "Excellent 🟢" if score >= 80
        else "Good 🟡" if score >= 60
        else "Needs Attention 🟠" if score >= 40
        else "Critical 🔴"
    )

    return (
        f"Budget Health Report:\n"
        f"  Health Score:        {score}/100 — {health_label}\n"
        f"  Savings Rate:        {savings_rate:.1f}% (target: ≥20%)\n"
        f"  Debt-to-Income:      {debt_to_income:.1f}% (target: <30%)\n"
        f"  Budget Remaining:    MYR {budget_remaining:,.2f}\n"
        f"  Goal Progress:       {ctx.goal_progress:.1f}% — {ctx.goal_description}\n"
    )


# ---------------------------------------------------------------------------
# Export list
# ---------------------------------------------------------------------------

FINANCIAL_TOOLS = [
    get_financial_summary,
    analyse_spending,
    calculate_budget_health,
]
