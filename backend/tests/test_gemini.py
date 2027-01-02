from types import SimpleNamespace

import httpx
import pytest

from app.core.config import ConfigurationError, Settings
from app.services import gemini
from app.services.gemini import (
    GeminiService,
    GeminiUnavailableError,
)


class FakeModels:
    def __init__(
        self,
        response: SimpleNamespace | None = None,
        error: Exception | None = None,
    ):
        self.response = response
        self.error = error
        self.request: dict[str, object] | None = None

    def generate_content(self, **request: object) -> SimpleNamespace:
        self.request = request
        if self.error:
            raise self.error
        if self.response is None:
            raise AssertionError("A fake response or error must be configured")
        return self.response


class FakeClient:
    def __init__(self, models: FakeModels):
        self.models = models


def configure_service(
    monkeypatch: pytest.MonkeyPatch,
    models: FakeModels,
    settings: Settings | None = None,
) -> None:
    configured_settings = settings or Settings("test-key", "test-model", 20)
    monkeypatch.setattr(gemini, "get_settings", lambda: configured_settings)
    monkeypatch.setattr(
        gemini.genai,
        "Client",
        lambda api_key, http_options: FakeClient(models),
    )


def test_generate_text_uses_configured_model_and_returns_response(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    models = FakeModels(response=SimpleNamespace(text="OK"))
    configure_service(monkeypatch, models)

    result = GeminiService().generate_text("Reply with OK only.")

    assert result == "OK"
    assert models.request == {
        "model": "test-model",
        "contents": "Reply with OK only.",
    }


def test_generate_with_audio_sends_audio_with_canonical_mime_type(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    models = FakeModels(response=SimpleNamespace(text="Audio analyzed"))
    configure_service(monkeypatch, models)

    result = GeminiService().generate_with_audio(
        "Analyze this recording.",
        b"audio-bytes",
        "audio/mp4",
    )

    assert result == "Audio analyzed"
    assert models.request is not None
    contents = models.request["contents"]
    assert isinstance(contents, list)
    assert contents[0].inline_data.data == b"audio-bytes"
    assert contents[0].inline_data.mime_type == "audio/mp4"
    assert contents[1] == "Analyze this recording."
    assert models.request["config"].response_mime_type == "application/json"


def test_generate_with_audio_text_returns_plain_text_without_json_config(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    models = FakeModels(response=SimpleNamespace(text="This is the transcript."))
    configure_service(monkeypatch, models)

    result = GeminiService().generate_with_audio_text(
        "Transcribe this recording.",
        b"audio-bytes",
        "audio/mp4",
    )

    assert result == "This is the transcript."
    assert models.request is not None
    contents = models.request["contents"]
    assert isinstance(contents, list)
    assert contents[0].inline_data.data == b"audio-bytes"
    assert contents[0].inline_data.mime_type == "audio/mp4"
    assert contents[1] == "Transcribe this recording."
    assert "config" not in models.request


def test_generate_with_reference_audio_prioritizes_native_audio(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    models = FakeModels(response=SimpleNamespace(text="Comparison complete"))
    configure_service(monkeypatch, models)

    result = GeminiService().generate_with_reference_audio(
        "Compare the recordings.",
        b"submitted-audio",
        "audio/mp4",
        b"native-audio",
    )

    assert result == "Comparison complete"
    assert models.request is not None
    contents = models.request["contents"]
    assert isinstance(contents, list)
    assert contents[0].inline_data.data == b"native-audio"
    assert contents[0].inline_data.mime_type == "audio/mpeg"
    assert contents[1].inline_data.data == b"submitted-audio"
    assert contents[1].inline_data.mime_type == "audio/mp4"
    assert contents[2] == "Compare the recordings."


def test_service_requires_api_key(monkeypatch: pytest.MonkeyPatch) -> None:
    configure_service(monkeypatch, FakeModels(), Settings(None, "test-model", 20))

    with pytest.raises(ConfigurationError, match="GEMINI_API_KEY"):
        GeminiService()


def test_generate_text_wraps_gemini_api_errors(monkeypatch: pytest.MonkeyPatch) -> None:
    from google.genai.errors import APIError

    models = FakeModels(error=APIError(503, "service unavailable"))
    configure_service(monkeypatch, models)

    with pytest.raises(GeminiUnavailableError, match="temporarily unavailable"):
        GeminiService().generate_text("Reply with OK only.")


def test_generate_text_maps_rate_limit_to_unavailable(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    from google.genai.errors import APIError

    models = FakeModels(error=APIError(429, "rate limited"))
    configure_service(monkeypatch, models)

    with pytest.raises(GeminiUnavailableError, match="temporarily unavailable"):
        GeminiService().generate_text("Reply with OK only.")


def test_generate_text_maps_timeouts_to_unavailable(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    models = FakeModels(error=httpx.ReadTimeout("request timed out"))
    configure_service(monkeypatch, models)

    with pytest.raises(GeminiUnavailableError, match="timed out"):
        GeminiService().generate_text("Reply with OK only.")
