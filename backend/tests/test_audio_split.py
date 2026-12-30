from pathlib import Path

from fastapi.testclient import TestClient

from app.api import audio_split as audio_split_api
from app.core.config import Settings
from app.main import app
from app.schemas.audio_split import AudioSegmentResult, AudioSplitResponse

client = TestClient(app)


class FakeSplitService:
    def split(self, audio, output_directory):
        assert audio.data == b"sample audio"
        assert audio.mime_type == "audio/mpeg"
        assert output_directory == Path("test_output").resolve()
        return [
            AudioSegmentResult(
                filename="segment_001.mp3",
                start=0,
                end=45,
                reason="段落の終わり",
            )
        ]


def configure_request(monkeypatch) -> None:
    monkeypatch.setattr(
        audio_split_api,
        "get_settings",
        lambda: Settings("test-key", "test-model", 1),
    )
    monkeypatch.setattr(
        audio_split_api,
        "AudioSplitService",
        lambda: FakeSplitService(),
    )


def test_split_endpoint_returns_segments(monkeypatch) -> None:
    configure_request(monkeypatch)

    response = client.post(
        "/api/v1/audio/split",
        data={"output_directory": "test_output"},
        files={"audio_file": ("sample.mp3", b"sample audio", "audio/mpeg")},
    )

    assert response.status_code == 200
    assert response.json()["saved_directory"] == str(Path("test_output").resolve())
    assert response.json()["segments"][0]["filename"] == "segment_001.mp3"


def test_split_endpoint_rejects_missing_output_directory() -> None:
    response = client.post(
        "/api/v1/audio/split",
        files={"audio_file": ("sample.mp3", b"sample audio", "audio/mpeg")},
    )

    assert response.status_code == 422
