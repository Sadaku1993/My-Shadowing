from pathlib import Path

import pytest

from app.services.audio import AudioPayload
from app.services.audio_splitter import (
    AudioSplitService,
    InvalidSplitResponse,
)


class FakeAnalyzer:
    def __init__(self, response: str):
        self.response = response
        self.prompt: str | None = None
        self.audio: bytes | None = None
        self.mime_type: str | None = None

    def generate_with_audio(
        self,
        prompt: str,
        audio: bytes,
        mime_type: str,
    ) -> str:
        self.prompt = prompt
        self.audio = audio
        self.mime_type = mime_type
        return self.response


VALID_RESPONSE = """{
  "segments": [
    {"start": 0, "end": 45.2, "reason": "段落の終わり"},
    {"start": 45.2, "end": 90.1, "reason": "話題の切り替わり"},
    {"start": 90.1, "end": 110.5, "reason": "音声の最後"}
  ]
}"""


def test_split_uses_gemini_natural_boundaries_and_saves_segments(
    monkeypatch: pytest.MonkeyPatch,
    tmp_path: Path,
) -> None:
    analyzer = FakeAnalyzer(VALID_RESPONSE)
    service = AudioSplitService(analyzer=analyzer)
    monkeypatch.setattr(service, "_probe_duration", lambda _: 110.5)
    split_calls: list[tuple[float, float]] = []
    monkeypatch.setattr(
        service,
        "_split_with_ffmpeg",
        lambda _, output, start, end: split_calls.append((start, end)),
    )

    result = service.split(
        AudioPayload(b"audio", "audio/mpeg"),
        tmp_path,
    )

    assert [segment.filename for segment in result] == [
        "segment_001.mp3",
        "segment_002.mp3",
        "segment_003.mp3",
    ]
    assert split_calls == [(0.0, 45.2), (45.2, 90.1), (90.1, 110.5)]
    assert analyzer.audio == b"audio"
    assert analyzer.mime_type == "audio/mpeg"
    assert "段落の切り替わり" in analyzer.prompt
    assert "音声の正確な長さは110.5000秒です" in analyzer.prompt
    assert "短い導入部分だけを区間にしないでください" in analyzer.prompt


def test_split_keeps_short_audio_as_one_segment(
    monkeypatch: pytest.MonkeyPatch,
    tmp_path: Path,
) -> None:
    analyzer = FakeAnalyzer("unused")
    service = AudioSplitService(analyzer=analyzer)
    monkeypatch.setattr(service, "_probe_duration", lambda _: 55.0)
    monkeypatch.setattr(
        service,
        "_split_with_ffmpeg",
        lambda *_: None,
    )

    result = service.split(
        AudioPayload(b"audio", "audio/wav"),
        tmp_path,
    )

    assert len(result) == 1
    assert result[0].filename == "segment_001.wav"
    assert result[0].start == 0
    assert result[0].end == 55
    assert analyzer.prompt is None


def test_split_rejects_invalid_gemini_boundaries(
    monkeypatch: pytest.MonkeyPatch,
    tmp_path: Path,
) -> None:
    response = VALID_RESPONSE.replace(
        '"start": 45.2, "end": 90.1',
        '"start": 46.0, "end": 90.1',
    )
    service = AudioSplitService(analyzer=FakeAnalyzer(response))
    monkeypatch.setattr(service, "_probe_duration", lambda _: 110.5)

    with pytest.raises(InvalidSplitResponse):
        service.split(
            AudioPayload(b"audio", "audio/mpeg"),
            tmp_path,
        )
