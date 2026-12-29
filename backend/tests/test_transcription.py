from fastapi.testclient import TestClient

from app.api import transcription as transcription_api
from app.core.config import Settings
from app.main import app
from app.schemas.transcription import TranscriptionResponse
from app.services.gemini import GeminiServiceError, GeminiUnavailableError
from app.services.transcription_service import InvalidTranscriptionResponse

client = TestClient(app)


class FakeTranscriptionService:
    def __init__(self):
        self.audio = None

    def transcribe(self, audio):
        self.audio = audio
        return TranscriptionResponse(text="This is the transcript.")


def configure_request(monkeypatch, service_factory=FakeTranscriptionService):
    service = service_factory()
    monkeypatch.setattr(
        transcription_api,
        "get_settings",
        lambda: Settings("test-key", "test-model", 1),
    )
    monkeypatch.setattr(
        transcription_api,
        "TranscriptionService",
        lambda settings=None: service,
    )
    return service


def post_audio(
    *,
    filename: str = "sample.m4a",
    content_type: str = "audio/mp4",
    audio: bytes = b"sample audio",
):
    return client.post(
        "/api/v1/transcription/create",
        files={"audio_file": (filename, audio, content_type)},
    )


def test_create_endpoint_returns_transcription(monkeypatch) -> None:
    service = configure_request(monkeypatch)

    response = post_audio()

    assert response.status_code == 200
    assert response.json() == {"text": "This is the transcript."}
    assert service.audio.data == b"sample audio"
    assert service.audio.mime_type == "audio/mp4"


def test_create_endpoint_rejects_unsupported_mime_type(monkeypatch) -> None:
    configure_request(monkeypatch)

    response = post_audio(filename="sample.wav", content_type="audio/mpeg")

    assert response.status_code == 415


def test_create_endpoint_rejects_empty_audio(monkeypatch) -> None:
    configure_request(monkeypatch)

    response = post_audio(audio=b"")

    assert response.status_code == 400


def test_create_endpoint_maps_provider_errors(monkeypatch) -> None:
    for error in (
        GeminiUnavailableError("private provider details"),
        GeminiServiceError("provider details"),
        InvalidTranscriptionResponse("model output"),
    ):
        class FailingService:
            def transcribe(self, audio):
                raise error

        configure_request(monkeypatch, lambda: FailingService())
        response = post_audio()

        assert response.status_code == (503 if isinstance(error, GeminiUnavailableError) else 502)
        assert "private provider details" not in response.text
        assert "provider details" not in response.text
        assert "model output" not in response.text
