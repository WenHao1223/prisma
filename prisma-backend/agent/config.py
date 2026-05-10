"""
config.py — Centralised settings loaded from environment / .env
"""
from functools import lru_cache
from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    model_config = SettingsConfigDict(
        env_file=".env",
        env_file_encoding="utf-8",
        extra="ignore",
    )

    # vLLM / LLM
    vllm_base_url: str = "http://localhost:8080/v1"
    model_name: str = "qwen-coder"
    model_temperature: float = 0.7
    model_max_tokens: int = 1024

    # Redis
    redis_url: str = "redis://localhost:6379/0"
    memory_ttl_seconds: int = 86400
    memory_fallback_enabled: bool = True

    # Server
    api_host: str = "0.0.0.0"
    api_port: int = 8000
    api_debug: bool = False
    cors_origins: str = "*"

    # Voice
    whisper_model: str = "base"
    tts_voice: str = "en-US-AriaNeural"
    voice_sample_rate: int = 16000

    # Agent
    agent_max_iterations: int = 10
    agent_verbose: bool = True

    # LangSmith tracing
    langsmith_tracing: bool = False
    langsmith_api_key: str = ""
    langsmith_project: str = "prisma-agent"
    langsmith_endpoint: str = "https://api.smith.langchain.com"

    @property
    def cors_origins_list(self) -> list[str]:
        return [o.strip() for o in self.cors_origins.split(",")]


@lru_cache
def get_settings() -> Settings:
    return Settings()
