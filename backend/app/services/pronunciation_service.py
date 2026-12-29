import json
import logging
from typing import Protocol

from pydantic import ValidationError

from app.core.config import Settings, get_settings
from app.prompts import load_pronunciation_evaluation_prompt
from app.schemas.pronunciation import EvaluationContent, PronunciationResponse
from app.services.audio import AudioPayload
from app.services.gemini import GeminiService

logger = logging.getLogger(__name__)


class PronunciationAnalyzer(Protocol):
    def generate_with_reference_audio(
        self,
        prompt: str,
        submitted_audio: bytes,
        submitted_mime_type: str,
        reference_audio: bytes,
        reference_mime_type: str = "audio/mpeg",
    ) -> str:
        ...


class InvalidEvaluationResponse(Exception):
    """Raised when Gemini returns evaluation data outside the required schema."""


class PronunciationService:
    _SCORE_WEIGHTS = {
        "pronunciation_score": 0.5,
        "fluency_score": 0.3,
        "intonation_score": 0.2,
    }

    def __init__(
        self,
        analyzer: PronunciationAnalyzer | None = None,
        settings: Settings | None = None,
    ) -> None:
        self._analyzer = analyzer or GeminiService()
        self._settings = settings or get_settings()

    def evaluate(
        self,
        reference_text: str,
        reference_audio: AudioPayload,
        audio: AudioPayload,
    ) -> PronunciationResponse:
        prompt = self._build_prompt(
            reference_text=reference_text,
        )
        response_text = self._analyzer.generate_with_reference_audio(
            prompt,
            audio.data,
            audio.mime_type,
            reference_audio.data,
            reference_audio.mime_type,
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
            script=reference_text,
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
        return load_pronunciation_evaluation_prompt(reference_text)
