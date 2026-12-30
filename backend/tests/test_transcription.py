from pathlib import Path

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
        return TranscriptionResponse(text="This is the transcript.", saved_path="")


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
        data={"output_directory": "test_output"},
        files={"audio_file": (filename, audio, content_type)},
    )


def test_create_endpoint_returns_transcription_and_saves_text(
    monkeypatch,
    tmp_path: Path,
) -> None:
    service = configure_request(monkeypatch)

    response = client.post(
        "/api/v1/transcription/create",
        data={"output_directory": str(tmp_path)},
        files={"audio_file": ("sample.m4a", b"sample audio", "audio/mp4")},
    )

    assert response.status_code == 200
    assert response.json()["text"] == "This is the transcript."
    assert response.json()["saved_path"] == str(
        (tmp_path / "reference_text.txt").resolve()
    )
    assert (tmp_path / "reference_text.txt").read_text(encoding="utf-8") == (
        "This is the transcript."
    )
    assert service.audio.data == b"sample audio"
    assert service.audio.mime_type == "audio/mp4"


def test_create_endpoint_saves_to_requested_filename(
    monkeypatch,
    tmp_path: Path,
) -> None:
    configure_request(monkeypatch)
    requested_path = tmp_path / "custom_text.txt"

    response = client.post(
        "/api/v1/transcription/create",
        data={
            "output_directory": str(requested_path),
        },
        files={"audio_file": ("sample.m4a", b"sample audio", "audio/mp4")},
    )

    assert response.status_code == 200
    assert response.json()["saved_path"] == str(requested_path.resolve())
    assert requested_path.read_text(encoding="utf-8") == (
        "This is the transcript."
    )


def test_create_endpoint_uses_default_filename_for_directory(
    monkeypatch,
    tmp_path: Path,
) -> None:
    configure_request(monkeypatch)

    response = client.post(
        "/api/v1/transcription/create",
        data={"output_directory": str(tmp_path)},
        files={"audio_file": ("sample.m4a", b"sample audio", "audio/mp4")},
    )

    assert response.status_code == 200
    assert (tmp_path / "reference_text.txt").read_text(encoding="utf-8") == (
        "This is the transcript."
    )


def test_create_endpoint_uses_optional_filename_for_directory(
    monkeypatch,
    tmp_path: Path,
) -> None:
    configure_request(monkeypatch)

    response = client.post(
        "/api/v1/transcription/create",
        data={
            "output_directory": str(tmp_path),
            "output_filename": "custom.txt",
        },
        files={"audio_file": ("sample.m4a", b"sample audio", "audio/mp4")},
    )

    assert response.status_code == 200
    assert (tmp_path / "custom.txt").read_text(encoding="utf-8") == (
        "This is the transcript."
    )


def test_create_endpoint_rejects_unsupported_mime_type(monkeypatch) -> None:
    configure_request(monkeypatch)

    response = post_audio(filename="sample.wav", content_type="audio/mpeg")

    assert response.status_code == 415


def test_create_endpoint_rejects_empty_audio(monkeypatch) -> None:
    configure_request(monkeypatch)

    response = post_audio(audio=b"")

    assert response.status_code == 400


def test_create_endpoint_rejects_missing_output_directory() -> None:
    response = client.post(
        "/api/v1/transcription/create",
        files={"audio_file": ("sample.m4a", b"sample audio", "audio/mp4")},
    )

    assert response.status_code == 422


def test_create_endpoint_rejects_blank_output_directory(monkeypatch) -> None:
    configure_request(monkeypatch)

    response = client.post(
        "/api/v1/transcription/create",
        data={"output_directory": "  "},
        files={"audio_file": ("sample.m4a", b"sample audio", "audio/mp4")},
    )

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
