from fastapi.testclient import TestClient

from app.api import pronunciation as pronunciation_api
from app.core.config import Settings
from app.main import app
from app.schemas.pronunciation import PronunciationResponse
from app.services.gemini import GeminiServiceError, GeminiUnavailableError
from app.services.pronunciation_service import InvalidEvaluationResponse

client = TestClient(app)

_RESPONSE = PronunciationResponse(
    overall_score=75,
    pronunciation_score=80,
    fluency_score=70,
    intonation_score=65,
    feedback="明瞭に話せています。",
    script="I would like to improve my English.",
    good_points=[],
    development_points=[],
)


class FakePronunciationService:
    def __init__(self, result: PronunciationResponse = _RESPONSE):
        self.result = result
        self.reference_text: str | None = None
        self.reference_audio = None
        self.audio = None

    def evaluate(self, reference_text: str, reference_audio, audio):
        self.reference_text = reference_text
        self.reference_audio = reference_audio
        self.audio = audio
        return self.result


def configure_request(
    monkeypatch,
    service_factory=FakePronunciationService,
):
    service = service_factory()
    monkeypatch.setattr(
        pronunciation_api,
        "get_settings",
        lambda: Settings("test-key", "test-model", 1),
    )
    monkeypatch.setattr(
        pronunciation_api,
        "PronunciationService",
        lambda settings=None: service,
    )
    return service


def post_audio(
    *,
    filename: str = "sample.m4a",
    content_type: str = "audio/mp4",
    audio: bytes = b"sample audio",
    reference_text: str = "I would like to improve my English.",
):
    return client.post(
        "/api/v1/pronunciation/evaluate",
        data={"reference_text": reference_text},
        files={
            "reference_audio_file": ("reference.mp3", b"reference audio", "audio/mpeg"),
            "audio_file": (filename, audio, content_type),
        },
    )


def test_evaluate_endpoint_returns_pronunciation_result(
    monkeypatch,
) -> None:
    service = configure_request(monkeypatch)

    response = post_audio()

    assert response.status_code == 200
    assert response.json()["overall_score"] == 75
    assert response.json()["script"] == "I would like to improve my English."
    assert service.reference_text == "I would like to improve my English."
    assert service.reference_audio.data == b"reference audio"
    assert service.reference_audio.mime_type == "audio/mpeg"
    assert service.audio.mime_type == "audio/mp4"
    assert service.audio.data == b"sample audio"


def test_evaluate_endpoint_rejects_blank_reference_text(monkeypatch) -> None:
    configure_request(monkeypatch)

    response = post_audio(reference_text="  ")

    assert response.status_code == 400


def test_evaluate_endpoint_rejects_unsupported_mime_type(monkeypatch) -> None:
    configure_request(monkeypatch)

    response = post_audio(filename="sample.wav", content_type="audio/mpeg")

    assert response.status_code == 415


def test_evaluate_endpoint_rejects_file_over_configured_limit(monkeypatch) -> None:
    configure_request(monkeypatch)

    response = post_audio(
        filename="sample.wav",
        content_type="audio/wav",
        audio=b"x" * (1024 * 1024 + 1),
    )

    assert response.status_code == 413


def test_evaluate_endpoint_returns_422_when_required_fields_are_missing() -> None:
    response = client.post("/api/v1/pronunciation/evaluate", data={})

    assert response.status_code == 422


def test_evaluate_endpoint_maps_gemini_unavailable_to_503(monkeypatch) -> None:
    class UnavailableService:
        def evaluate(self, reference_text, reference_audio, audio):
            raise GeminiUnavailableError("private provider details")

    configure_request(monkeypatch, lambda: UnavailableService())

    response = post_audio()

    assert response.status_code == 503
    assert response.json()["detail"] == "AI評価サービスを利用できません"
    assert "private provider details" not in response.text


def test_evaluate_endpoint_maps_provider_and_schema_errors_to_502(monkeypatch) -> None:
    for error in (
        GeminiServiceError("provider details"),
        InvalidEvaluationResponse("model output"),
    ):
        class FailingService:
            def evaluate(self, reference_text, reference_audio, audio):
                raise error

        configure_request(monkeypatch, lambda: FailingService())
        response = post_audio()

        assert response.status_code == 502
        assert "provider details" not in response.text
        assert "model output" not in response.text
