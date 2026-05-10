"""
agents/voice_agent.py — Real-time voice call handler.

Protocol (WebSocket binary + JSON frames):
  Client → Server:
    - Binary frames:  raw 16-bit PCM audio chunks (16 kHz, mono)
    - JSON frame:     {"type": "end_of_speech"}  — signals end of utterance

  Server → Client:
    - {"type": "transcript", "transcript": "<what you said>"}
    - {"type": "response", "text": "<agent reply>", "audio_b64": "<base64 mp3>",
       "tools_used": [...]}
    - {"type": "error", "text": "<message>"}

The server accumulates PCM until "end_of_speech", runs Whisper, sends the
transcript to the orchestrator, then synthesises the reply with edge-tts.
"""
from __future__ import annotations

import asyncio
import base64
import io
import json
import logging
import tempfile
from pathlib import Path
from typing import TYPE_CHECKING

import numpy as np

if TYPE_CHECKING:
    from fastapi import WebSocket

from config import get_settings
from memory import MemoryUnavailableError
from schemas import ChatMessage, FinancialContext

logger = logging.getLogger(__name__)
settings = get_settings()

# Lazy imports so the server starts even if optional deps are missing
_whisper_model = None


def _get_whisper():
    global _whisper_model
    if _whisper_model is None:
        import whisper  # type: ignore
        logger.info("Loading Whisper model: %s", settings.whisper_model)
        _whisper_model = whisper.load_model(settings.whisper_model)
    return _whisper_model


async def _transcribe_pcm(pcm_bytes: bytes) -> str:
    """Run Whisper on raw 16-bit PCM bytes (16 kHz, mono)."""
    loop = asyncio.get_event_loop()

    def _sync():
        audio_np = np.frombuffer(pcm_bytes, dtype=np.int16).astype(np.float32) / 32768.0
        result = _get_whisper().transcribe(audio_np, language="en", fp16=False)
        return result["text"].strip()

    return await loop.run_in_executor(None, _sync)


async def _synthesise_speech(text: str) -> bytes:
    """Use edge-tts to synthesise *text* → MP3 bytes."""
    import edge_tts  # type: ignore

    communicate = edge_tts.Communicate(text, voice=settings.tts_voice)
    audio_chunks: list[bytes] = []

    async for chunk in communicate.stream():
        if chunk["type"] == "audio":
            audio_chunks.append(chunk["data"])

    return b"".join(audio_chunks)


async def _cleanup_prompt(raw: str, llm) -> str:
    """Optional: clean up Whisper transcript with the LLM."""
    from prompts import TRANSCRIPT_CLEANUP_PROMPT
    from langchain_core.messages import HumanMessage

    prompt = TRANSCRIPT_CLEANUP_PROMPT.format(raw_transcript=raw)
    try:
        resp = await llm.ainvoke([HumanMessage(content=prompt)])
        return resp.content.strip()
    except Exception:
        return raw  # fall back to raw transcript


class VoiceAgent:
    """Manages one real-time voice session per WebSocket connection."""

    def __init__(
        self,
        websocket: "WebSocket",
        user_id: str,
        orchestrator,           # OrchestratorAgent
        memory_store,           # ConversationMemory
    ) -> None:
        self._ws = websocket
        self._user_id = user_id
        self._orchestrator = orchestrator
        self._memory = memory_store
        self._pcm_buffer: list[bytes] = []

    async def run(self) -> None:
        """Main loop — receive audio chunks, process on end_of_speech."""
        try:
            while True:
                data = await self._ws.receive()

                # Binary audio chunk
                if "bytes" in data and data["bytes"]:
                    self._pcm_buffer.append(data["bytes"])

                # JSON control frame
                elif "text" in data and data["text"]:
                    frame = json.loads(data["text"])
                    if frame.get("type") == "end_of_speech":
                        await self._process_utterance()
                    # future: handle "financial_context" frames here

        except Exception as exc:
            logger.warning("Voice session ended: %s", exc)

    async def _process_utterance(self) -> None:
        if not self._pcm_buffer:
            return

        pcm = b"".join(self._pcm_buffer)
        self._pcm_buffer.clear()

        # 1. Transcribe
        try:
            transcript = await _transcribe_pcm(pcm)
        except Exception as exc:
            await self._send({"type": "error", "text": f"Transcription failed: {exc}"})
            return

        if not transcript:
            return

        await self._send({"type": "transcript", "transcript": transcript})

        # 2. Run orchestrator
        try:
            history = await self._memory.get_recent(self._user_id, n=20)
        except MemoryUnavailableError:
            await self._send(
                {
                    "type": "error",
                    "text": (
                        "Conversation memory is unavailable because Redis is not "
                        "reachable. Start Redis or update REDIS_URL and try again."
                    ),
                }
            )
            return
        result = await self._orchestrator.run(
            user_id=self._user_id,
            user_message=transcript,
            history=history,
            financial_context=None,   # voice sessions don't carry financial ctx yet
        )
        reply_text = result["reply"]

        # 3. Persist exchange
        try:
            await self._memory.add_exchange(self._user_id, transcript, reply_text)
        except MemoryUnavailableError:
            await self._send(
                {
                    "type": "error",
                    "text": (
                        "The reply was generated, but it could not be saved because "
                        "Redis is not reachable."
                    ),
                }
            )
            return

        # 4. Synthesise speech
        try:
            audio_bytes = await _synthesise_speech(reply_text)
            audio_b64 = base64.b64encode(audio_bytes).decode()
        except Exception as exc:
            logger.warning("TTS failed: %s", exc)
            audio_b64 = None

        await self._send(
            {
                "type": "response",
                "text": reply_text,
                "audio_b64": audio_b64,
                "tools_used": result["tools_used"],
            }
        )

    async def _send(self, payload: dict) -> None:
        await self._ws.send_text(json.dumps(payload))
