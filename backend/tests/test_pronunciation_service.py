import pytest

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
  "good_points": [
    {
      "phrase": "launched",
      "category": "消失",
      "feedback": "d音の消失を捉え、正解音声に近い発話になっています。",
      "advice": null
    }
  ],
  "development_points": [
    {
      "phrase": "about",
      "category": "消失",
      "feedback": "t音が残り、正解音声との差が見られます。",
      "advice": "t音を消失させ、アバウのように発話してみましょう。"
    }
  ]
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
        AudioPayload(b"reference", "audio/mpeg"),
        AudioPayload(b"audio", "audio/mpeg"),
    )

    assert result.overall_score == 73
    assert result.pronunciation_score == 80
    assert result.fluency_score == 60
    assert result.intonation_score is None
    assert gemini_service.audio == b"audio"
    assert gemini_service.mime_type == "audio/mpeg"
    assert gemini_service.reference_audio == b"reference"
    assert "ネイティブ音声" in gemini_service.prompt
    assert "テキストデータ" in gemini_service.prompt
    sound_change_priority = gemini_service.prompt.index(
        "1. 4種類の音の変化（連結・消失・フラップのT・弱系）を優先して確認する"
    )
    reference_difference_priority = gemini_service.prompt.index(
        "2. ネイティブ正解音声（添付音声の1つ目）と提出音声を比較し、"
    )
    assert sound_change_priority < reference_difference_priority
    assert "3. ネイティブ正解音声を基準として" not in gemini_service.prompt
    assert "4. テキストデータを補助資料として" not in gemini_service.prompt
    assert "連結" in gemini_service.prompt
    assert "消失" in gemini_service.prompt
    assert "フラップのT" in gemini_service.prompt
    assert "弱系" in gemini_service.prompt
    assert "正解音声との差" in gemini_service.prompt
    assert "Stand up -> 「スタンドアップ」ではなく「スタンダップ」" in gemini_service.prompt
    assert "good morning -> 「グッドモーニング」ではなく「グッモーニング」" in gemini_service.prompt
    assert "water -> 「ウォーター」ではなく「ウォーラ」" in gemini_service.prompt
    assert "I like him -> 「アイライクヒム」ではなく「アイライキィム」" in gemini_service.prompt
    assert "take it -> 「テイクイット」ではなく「テイキット」" in gemini_service.prompt
    assert "first light -> 「ファーストライト」ではなく「ファースライト」" in gemini_service.prompt
    assert "butter -> 「バター」ではなく「バラ」" in gemini_service.prompt
    assert "to the ->" not in gemini_service.prompt
    assert "from the ->" not in gemini_service.prompt
    assert "can you ->" not in gemini_service.prompt
    assert "参考例出典:" not in gemini_service.prompt
    assert "発話方法をアドバイスする場合は" in gemini_service.prompt
    assert "カタカナで発話方法を示してください" in gemini_service.prompt
    assert result.script == "I would like to improve my English."
    assert result.good_points[0].category == "消失"
    assert result.development_points[0].advice == "t音を消失させ、アバウのように発話してみましょう。"


def test_evaluate_returns_null_overall_when_all_scores_are_unavailable() -> None:
    response = VALID_RESPONSE.replace(
        '"pronunciation_score": 80,\n  "fluency_score": 60',
        '"pronunciation_score": null,\n  "fluency_score": null',
    )
    service = PronunciationService(analyzer=FakeGeminiService(response))

    result = service.evaluate(
        "Sample.",
        AudioPayload(b"reference", "audio/mpeg"),
        AudioPayload(b"audio", "audio/wav"),
    )

    assert result.overall_score is None


@pytest.mark.parametrize(
    "response",
    [
        "not json",
        VALID_RESPONSE.replace('"pronunciation_score": 80', '"pronunciation_score": 101'),
        VALID_RESPONSE.replace('"phrase": "launched",', '"unexpected": "value",'),
        VALID_RESPONSE.replace('"advice": null', '"advice": "改善方法"'),
        VALID_RESPONSE.replace(
            '"advice": "t音を消失させ、アバウのように発話してみましょう。"',
            '"advice": null',
        ),
        VALID_RESPONSE.replace('"category": "消失"', '"category": "未定義カテゴリ"'),
    ],
)
def test_evaluate_rejects_invalid_gemini_responses(response: str) -> None:
    service = PronunciationService(analyzer=FakeGeminiService(response))

    with pytest.raises(InvalidEvaluationResponse):
        service.evaluate(
            "Sample.",
            AudioPayload(b"reference", "audio/mpeg"),
            AudioPayload(b"audio", "audio/wav"),
        )
