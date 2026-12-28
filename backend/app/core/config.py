import os
from dataclasses import dataclass

from dotenv import load_dotenv


class ConfigurationError(Exception):
    """Raised when backend configuration values are invalid."""


@dataclass(frozen=True)
class Settings:
    gemini_api_key: str | None
    gemini_model: str | None
    max_audio_size_mb: int
    native_reference_audio_path: str = "test_audio/correct_audio.mp3"
    reference_text_path: str = "test_audio/reference.txt"


def get_settings() -> Settings:
    load_dotenv()

    raw_max_audio_size = os.getenv("MAX_AUDIO_SIZE_MB", "20")
    try:
        max_audio_size_mb = int(raw_max_audio_size)
    except ValueError as exc:
        raise ConfigurationError("MAX_AUDIO_SIZE_MB must be a positive integer") from exc

    if max_audio_size_mb <= 0:
        raise ConfigurationError("MAX_AUDIO_SIZE_MB must be a positive integer")

    api_key = os.getenv("GEMINI_API_KEY")
    model = os.getenv("GEMINI_MODEL")
    return Settings(
        gemini_api_key=api_key.strip() if api_key else None,
        gemini_model=model.strip() if model else None,
        max_audio_size_mb=max_audio_size_mb,
        native_reference_audio_path=os.getenv(
            "NATIVE_REFERENCE_AUDIO_PATH",
            "test_audio/correct_audio.mp3",
        ).strip(),
        reference_text_path=os.getenv(
            "REFERENCE_TEXT_PATH",
            "test_audio/reference.txt",
        ).strip(),
    )
