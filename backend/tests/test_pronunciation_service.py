from pathlib import Path

import pytest
from app.core.config import ConfigurationError, Settings
from app.services.audio import AudioPayload
from app.services.pronunciation_service import (
    InvalidEvaluationResponse,
    PronunciationService,
)

VALID_RESPONSE = """{
  "pronunciation_score": 80,
  "fluency_score": 60,
  "intonation_score": null,
  "feedback": "イントネーションは音声から十分に評価できませんでした。",
  "word_feedback": [
    {
      "word": "improve",
      "issue": "語尾が不明瞭です。",
      "advice": "語尾の音を意識しましょう。"
    }
  ],
  "strengths": ["話す速度が適切です。"],
  "improvement_points": ["語尾を明瞭に発音しましょう。"]
}"""


class FakeGeminiService:
    def __init__(self, response: str):
        self.response = response
        self.prompt: str | None = None
        self.audio: bytes | None = None
        self.mime_type: str | None = None
        self.reference_audio: bytes | None = None

    def generate_with_reference_audio(
        self,
        prompt: str,
        submitted_audio: bytes,
        submitted_mime_type: str,
        reference_audio: bytes,
        reference_mime_type: str = "audio/mpeg",
    ) -> str:
        self.prompt = prompt
        self.audio = submitted_audio
        self.mime_type = submitted_mime_type
        self.reference_audio = reference_audio
        return self.response


def test_evaluate_parses_scores_and_renormalizes_available_weights() -> None:
    gemini_service = FakeGeminiService(VALID_RESPONSE)
    service = PronunciationService(analyzer=gemini_service)

    result = service.evaluate(
        "I would like to improve my English.",
        AudioPayload(b"audio", "audio/mpeg"),
    )

    assert result.overall_score == 73
    assert result.pronunciation_score == 80
    assert result.fluency_score == 60
    assert result.intonation_score is None
    assert gemini_service.audio == b"audio"
    assert gemini_service.mime_type == "audio/mpeg"
    assert gemini_service.reference_audio
    assert "ネイティブ音声" in gemini_service.prompt
    assert "テキストデータ" in gemini_service.prompt


def test_evaluate_returns_null_overall_when_all_scores_are_unavailable() -> None:
    response = VALID_RESPONSE.replace(
        '"pronunciation_score": 80,\n  "fluency_score": 60',
        '"pronunciation_score": null,\n  "fluency_score": null',
    )
    service = PronunciationService(analyzer=FakeGeminiService(response))

    result = service.evaluate("Sample.", AudioPayload(b"audio", "audio/wav"))

    assert result.overall_score is None


def test_evaluate_resolves_configured_reference_paths(tmp_path: Path) -> None:
    reference_audio = tmp_path / "native.wav"
    reference_text = tmp_path / "reference.txt"
    reference_audio.write_bytes(b"native-audio")
    reference_text.write_text("Configured reference text.", encoding="utf-8")
    settings = Settings(
        "test-key",
        "test-model",
        20,
        native_reference_audio_path=str(reference_audio),
        reference_text_path=str(reference_text),
    )
    gemini_service = FakeGeminiService(VALID_RESPONSE)

    result = PronunciationService(
        analyzer=gemini_service,
        settings=settings,
    ).evaluate(
        "Submitted reference text.",
        AudioPayload(b"submitted-audio", "audio/mpeg"),
    )

    assert result.overall_score == 73
    assert gemini_service.reference_audio == b"native-audio"
    assert "Configured reference text." in gemini_service.prompt
    assert "Submitted reference text." not in gemini_service.prompt


def test_evaluate_reports_missing_reference_asset(tmp_path: Path) -> None:
    settings = Settings(
        "test-key",
        "test-model",
        20,
        native_reference_audio_path=str(tmp_path / "missing.mp3"),
        reference_text_path=str(tmp_path / "missing.txt"),
    )

    with pytest.raises(ConfigurationError, match="Reference asset could not be read"):
        PronunciationService(
            analyzer=FakeGeminiService(VALID_RESPONSE),
            settings=settings,
        ).evaluate(
            "Submitted reference text.",
            AudioPayload(b"submitted-audio", "audio/mpeg"),
        )


@pytest.mark.parametrize(
    "response",
    [
        "not json",
        VALID_RESPONSE.replace('"pronunciation_score": 80', '"pronunciation_score": 101'),
        VALID_RESPONSE.replace('"word": "improve",', '"unexpected": "value",'),
    ],
)
def test_evaluate_rejects_invalid_gemini_responses(response: str) -> None:
    service = PronunciationService(analyzer=FakeGeminiService(response))

    with pytest.raises(InvalidEvaluationResponse):
        service.evaluate("Sample.", AudioPayload(b"audio", "audio/wav"))
