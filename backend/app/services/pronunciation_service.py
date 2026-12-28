import json
import logging
from typing import Protocol

from pydantic import ValidationError

from app.schemas.pronunciation import EvaluationContent, PronunciationResponse
from app.services.audio import AudioPayload
from app.services.gemini import GeminiService

logger = logging.getLogger(__name__)


class PronunciationAnalyzer(Protocol):
    def generate_with_audio(self, prompt: str, audio: bytes, mime_type: str) -> str:
        ...


class InvalidEvaluationResponse(Exception):
    """Raised when Gemini returns evaluation data outside the required schema."""


class PronunciationService:
    _SCORE_WEIGHTS = {
        "pronunciation_score": 0.5,
        "fluency_score": 0.3,
        "intonation_score": 0.2,
    }

    def __init__(self, analyzer: PronunciationAnalyzer | None = None) -> None:
        self._analyzer = analyzer or GeminiService()

    def evaluate(
        self,
        reference_text: str,
        audio: AudioPayload,
    ) -> PronunciationResponse:
        response_text = self._analyzer.generate_with_audio(
            self._build_prompt(reference_text),
            audio.data,
            audio.mime_type,
        )
        try:
            response_data = json.loads(response_text)
        except json.JSONDecodeError as exc:
            logger.error("Gemini evaluation response was not valid JSON")
            raise InvalidEvaluationResponse(
                "Gemini returned an invalid evaluation response"
            ) from exc

        try:
            evaluation = EvaluationContent.model_validate(response_data)
        except ValidationError as exc:
            logger.error("Gemini evaluation response failed schema validation")
            raise InvalidEvaluationResponse(
                "Gemini returned an invalid evaluation response"
            ) from exc

        return PronunciationResponse(
            **evaluation.model_dump(),
            overall_score=self._calculate_overall_score(evaluation),
        )

    @classmethod
    def _calculate_overall_score(cls, evaluation: EvaluationContent) -> int | None:
        scores = (
            (evaluation.pronunciation_score, cls._SCORE_WEIGHTS["pronunciation_score"]),
            (evaluation.fluency_score, cls._SCORE_WEIGHTS["fluency_score"]),
            (evaluation.intonation_score, cls._SCORE_WEIGHTS["intonation_score"]),
        )
        available_scores = [(score, weight) for score, weight in scores if score is not None]
        if not available_scores:
            return None

        weighted_total = sum(score * weight for score, weight in available_scores)
        available_weight = sum(weight for _, weight in available_scores)
        return int(weighted_total / available_weight + 0.5)

    @staticmethod
    def _build_prompt(reference_text: str) -> str:
        return f"""添付された英語音声を実際に聞いて、お手本英文と比較してください。
添付音声があるものとして分析し、音声がないとは答えないでください。

お手本英文:
{reference_text}

スコアは添付音声に基づき、確認できない項目はnullにしてください。
0から100の整数またはnullを使用し、フィードバックは日本語で記載してください。
以下のJSONオブジェクトだけを返してください。Markdownやコードフェンスは付けないでください。

{{
  "pronunciation_score": 0,
  "fluency_score": 0,
  "intonation_score": 0,
  "feedback": "日本語の全体評価",
  "word_feedback": [
    {{"word": "improve", "issue": "問題点", "advice": "改善方法"}}
  ],
  "strengths": ["良かった点"],
  "improvement_points": ["改善点"]
}}
"""
