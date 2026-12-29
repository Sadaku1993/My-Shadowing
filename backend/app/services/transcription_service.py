import logging
from typing import Protocol

from app.core.config import Settings, get_settings
from app.prompts import load_audio_transcription_prompt
from app.schemas.transcription import TranscriptionResponse
from app.services.audio import AudioPayload
from app.services.gemini import GeminiService

logger = logging.getLogger(__name__)


class TranscriptionAnalyzer(Protocol):
    def generate_with_audio_text(
        self,
        prompt: str,
        audio: bytes,
        mime_type: str,
    ) -> str:
        ...


class InvalidTranscriptionResponse(Exception):
    """Raised when Gemini returns no usable transcription text."""


class TranscriptionService:
    def __init__(
        self,
        analyzer: TranscriptionAnalyzer | None = None,
        settings: Settings | None = None,
    ) -> None:
        self._analyzer = analyzer or GeminiService()
        self._settings = settings or get_settings()

    def transcribe(self, audio: AudioPayload) -> TranscriptionResponse:
        response_text = self._analyzer.generate_with_audio_text(
            load_audio_transcription_prompt(),
            audio.data,
            audio.mime_type,
        )
        text = response_text.strip()
        if not text:
            logger.error("Gemini transcription response was empty")
            raise InvalidTranscriptionResponse(
                "Gemini returned an empty transcription"
            )
        return TranscriptionResponse(text=text)
