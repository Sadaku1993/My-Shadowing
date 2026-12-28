import json
import logging
from pathlib import Path
from typing import Protocol

from pydantic import ValidationError

from app.core.config import ConfigurationError, Settings, get_settings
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
        audio: AudioPayload,
    ) -> PronunciationResponse:
        backend_dir = Path(__file__).resolve().parents[2]
        reference_text_path = self._resolve_asset_path(
            self._settings.reference_text_path,
            backend_dir,
        )
        reference_audio_path = self._resolve_asset_path(
            self._settings.native_reference_audio_path,
            backend_dir,
        )
        try:
            reference_text_asset = reference_text_path.read_text(
                encoding="utf-8"
            ).strip()
            reference_audio_asset = reference_audio_path.read_bytes()
        except OSError as exc:
            raise ConfigurationError(
                f"Reference asset could not be read: {exc}"
            ) from exc

        prompt = self._build_prompt(
            reference_text=reference_text_asset or reference_text,
        )
        response_text = self._analyzer.generate_with_reference_audio(
            prompt,
            audio.data,
            audio.mime_type,
            reference_audio_asset,
            self._mime_type_for_path(reference_audio_path),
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

    @staticmethod
    def _resolve_asset_path(asset_path: str, backend_dir: Path) -> Path:
        path = Path(asset_path).expanduser()
        if not path.is_absolute():
            path = backend_dir / path
        return path.resolve()

    @staticmethod
    def _mime_type_for_path(path: Path) -> str:
        return {
            ".mp3": "audio/mpeg",
            ".m4a": "audio/mp4",
            ".wav": "audio/wav",
        }.get(path.suffix.lower(), "application/octet-stream")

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
        return f"""添付された2つの英語音声とテキストデータを比較して、提出音声を添削してください。

優先順位:
1. ネイティブ音声（添付音声の1つ目）を基準として、発音・リズム・イントネーションを比較する
2. テキストデータを補助資料として、読み上げ内容の一致と単語単位の問題を確認する

お手本英文:
{reference_text}

添付音声の1つ目はネイティブの正解音声、2つ目は提出音声です。
提出音声がネイティブ音声とどの点で異なるかを優先して評価してください。
確認できない項目はnullにしてください。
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
