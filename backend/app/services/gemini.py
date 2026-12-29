import logging

import httpx
from google import genai
from google.genai import types
from google.genai.errors import APIError

from app.core.config import ConfigurationError, get_settings

logger = logging.getLogger(__name__)


class GeminiServiceError(Exception):
    """Raised when Gemini cannot provide a usable response."""


class GeminiUnavailableError(GeminiServiceError):
    """Raised when Gemini is rate limited or temporarily unavailable."""


class GeminiService:
    def __init__(self) -> None:
        settings = get_settings()
        if not settings.gemini_api_key:
            raise ConfigurationError("GEMINI_API_KEY is not configured")
        if not settings.gemini_model:
            raise ConfigurationError("GEMINI_MODEL is not configured")

        self._model = settings.gemini_model
        self._client = genai.Client(
            api_key=settings.gemini_api_key,
            http_options=types.HttpOptions(timeout=30_000),
        )

    def generate_text(self, prompt: str) -> str:
        return self._generate_content(prompt)

    def generate_with_audio(self, prompt: str, audio: bytes, mime_type: str) -> str:
        audio_part = types.Part.from_bytes(data=audio, mime_type=mime_type)
        return self._generate_content(
            [audio_part, prompt],
            json_response=True,
        )

    def generate_with_audio_text(
        self,
        prompt: str,
        audio: bytes,
        mime_type: str,
    ) -> str:
        audio_part = types.Part.from_bytes(data=audio, mime_type=mime_type)
        return self._generate_content([audio_part, prompt])

    def generate_with_reference_audio(
        self,
        prompt: str,
        submitted_audio: bytes,
        submitted_mime_type: str,
        reference_audio: bytes,
        reference_mime_type: str = "audio/mpeg",
    ) -> str:
        reference_part = types.Part.from_bytes(
            data=reference_audio,
            mime_type=reference_mime_type,
        )
        submitted_part = types.Part.from_bytes(
            data=submitted_audio,
            mime_type=submitted_mime_type,
        )
        return self._generate_content(
            [reference_part, submitted_part, prompt],
            json_response=True,
        )

    def _generate_content(
        self,
        contents: str | list[str | types.Part],
        *,
        json_response: bool = False,
    ) -> str:
        try:
            if json_response:
                response = self._client.models.generate_content(
                    model=self._model,
                    contents=contents,
                    config=types.GenerateContentConfig(
                        response_mime_type="application/json",
                    ),
                )
            else:
                response = self._client.models.generate_content(
                    model=self._model,
                    contents=contents,
                )
        except APIError as exc:
            logger.error(
                "Gemini API request failed (code=%s, type=%s)",
                exc.code,
                type(exc).__name__,
            )
            if exc.code in {429, 500, 502, 503, 504}:
                raise GeminiUnavailableError("Gemini API is temporarily unavailable") from exc
            raise GeminiServiceError("Gemini API request failed") from exc
        except httpx.TimeoutException as exc:
            logger.error("Gemini API request timed out (%s)", type(exc).__name__)
            raise GeminiUnavailableError("Gemini API request timed out") from exc
        except httpx.RequestError as exc:
            logger.error("Gemini API transport failed (%s)", type(exc).__name__)
            raise GeminiServiceError("Gemini API request failed") from exc

        if not response.text:
            raise GeminiServiceError("Gemini returned an empty response")
        return response.text
