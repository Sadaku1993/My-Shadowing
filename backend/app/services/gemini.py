import logging

from google import genai
from google.genai import types
from google.genai.errors import APIError

from app.core.config import ConfigurationError, get_settings

logger = logging.getLogger(__name__)


class GeminiServiceError(Exception):
    """Raised when Gemini cannot provide a usable response."""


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
        try:
            response = self._client.models.generate_content(
                model=self._model,
                contents=prompt,
            )
        except APIError as exc:
            logger.error("Gemini API request failed (%s)", type(exc).__name__)
            raise GeminiServiceError("Gemini API request failed") from exc

        if not response.text:
            raise GeminiServiceError("Gemini returned an empty response")
        return response.text
