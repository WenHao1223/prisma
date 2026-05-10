"""
routers/voice.py — WebSocket endpoint for real-time voice calls.

WS /api/v1/voice/{user_id}

Protocol documented in agents/voice_agent.py.
"""
from __future__ import annotations

from fastapi import APIRouter, WebSocket, WebSocketDisconnect, Depends

from agents import OrchestratorAgent
from agents.voice_agent import VoiceAgent
from memory import ConversationMemory

from .deps import get_memory_store, get_orchestrator

router = APIRouter(prefix="/api/v1/voice", tags=["voice"])


@router.websocket("/{user_id}")
async def voice_call(
    websocket: WebSocket,
    user_id: str,
    orchestrator: OrchestratorAgent = Depends(get_orchestrator),
    memory: ConversationMemory = Depends(get_memory_store),
) -> None:
    """
    Real-time voice WebSocket.

    Flutter sends raw PCM audio chunks as binary frames.
    Send {"type": "end_of_speech"} to trigger transcription + agent reply.
    The server responds with transcript + text + base64 MP3 audio.
    """
    await websocket.accept()
    agent = VoiceAgent(
        websocket=websocket,
        user_id=user_id,
        orchestrator=orchestrator,
        memory_store=memory,
    )
    try:
        await agent.run()
    except WebSocketDisconnect:
        pass
