from fastapi.testclient import TestClient

from app.api import reference_process as reference_process_api
from app.core.config import Settings
from app.main import app
from app.schemas.reference_process import ReferenceProcessSegment

client = TestClient(app)


class FakeReferenceProcessService:
    def process(self, source_filename, audio, output_directory):
        assert source_filename == "reference_audio.mp3"
        assert audio.data == b"sample audio"
        assert output_directory.name == "process" or output_directory.name != ""
        return [
            ReferenceProcessSegment(
                audio_filename="reference_audio_001.mp3",
                text_filename="reference_audio_001.txt",
                start=0,
                end=42,
                reason="段落の終わり",
                text="Transcript",
            )
        ]


def test_process_endpoint_returns_integrated_result(monkeypatch) -> None:
    monkeypatch.setattr(
        reference_process_api,
        "get_settings",
        lambda: Settings("test-key", "test-model", 1),
    )
    monkeypatch.setattr(
        reference_process_api,
        "ReferenceProcessService",
        lambda: FakeReferenceProcessService(),
    )

    response = client.post(
        "/api/v1/reference/process",
        data={"output_directory": "test_audio/process"},
        files={"audio_file": ("reference_audio.mp3", b"sample audio", "audio/mpeg")},
    )

    assert response.status_code == 200
    assert response.json()["source_filename"] == "reference_audio.mp3"
    assert response.json()["segments"][0]["text_filename"] == (
        "reference_audio_001.txt"
    )


def test_process_endpoint_accepts_missing_output_directory(monkeypatch) -> None:
    monkeypatch.setattr(
        reference_process_api,
        "get_settings",
        lambda: Settings("test-key", "test-model", 1),
    )
    monkeypatch.setattr(
        reference_process_api,
        "ReferenceProcessService",
        lambda: FakeReferenceProcessService(),
    )
    response = client.post(
        "/api/v1/reference/process",
        files={"audio_file": ("reference_audio.mp3", b"sample audio", "audio/mpeg")},
    )

    assert response.status_code == 200
    assert response.json()["process_id"]
