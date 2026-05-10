"""
routers/health.py — Health check endpoint.
"""
from __future__ import annotations

import httpx
from fastapi import APIRouter

from config import get_settings
from schemas import HealthResponse

router = APIRouter(prefix="/api/v1", tags=["health"])
settings = get_settings()


@router.get("/health", response_model=HealthResponse)
async def health() -> HealthResponse:
    # Check vLLM reachability
    model_status = "unreachable"
    try:
        async with httpx.AsyncClient(timeout=3.0) as client:
            r = await client.get(f"{settings.vllm_base_url.rstrip('/v1')}/health")
            if r.status_code == 200:
                model_status = "ok"
    except Exception:
        pass

    # Check Redis
    redis_status = "unreachable"
    try:
        import redis.asyncio as aioredis

        r = aioredis.from_url(settings.redis_url)
        await r.ping()
        redis_status = "ok"
        await r.aclose()
    except Exception:
        pass

    return HealthResponse(
        status="ok" if model_status == "ok" and redis_status == "ok" else "degraded",
        model=model_status,
        redis=redis_status,
    )
