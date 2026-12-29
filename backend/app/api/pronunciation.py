import logging

from fastapi import APIRouter, File, Form, HTTPException, UploadFile

from app.core.config import ConfigurationError, get_settings
from app.schemas.pronunciation import PronunciationResponse
from app.services.audio import (
    AudioTooLargeError,
    EmptyAudioError,
    UnsupportedAudioError,
    validate_audio_upload,
)
from app.services.gemini import (
    GeminiServiceError,
    GeminiUnavailableError,
)
from app.services.pronunciation_service import (
    InvalidEvaluationResponse,
    PronunciationService,
)

router = APIRouter(prefix="/api/v1/pronunciation", tags=["pronunciation"])
logger = logging.getLogger(__name__)


@router.post("/evaluate", response_model=PronunciationResponse)
async def evaluate_pronunciation(
    reference_text: str = Form(...),
    reference_audio_file: UploadFile = File(...),
    audio_file: UploadFile = File(...),
) -> PronunciationResponse:
    if not reference_text.strip():
        raise HTTPException(status_code=400, detail="リクエスト内容を確認してください")

    try:
        settings = get_settings()
    except ConfigurationError as exc:
        logger.error("Backend configuration is invalid: %s", exc)
        raise HTTPException(
            status_code=503,
            detail="AI評価サービスを利用できません",
        ) from exc

    max_size_bytes = settings.max_audio_size_mb * 1024 * 1024
    try:
        reference_audio = validate_audio_upload(
            reference_audio_file.filename,
            reference_audio_file.content_type,
            await reference_audio_file.read(max_size_bytes + 1),
            settings.max_audio_size_mb,
        )
        audio = validate_audio_upload(
            audio_file.filename,
            audio_file.content_type,
            await audio_file.read(max_size_bytes + 1),
            settings.max_audio_size_mb,
        )
    except AudioTooLargeError as exc:
        raise HTTPException(status_code=413, detail="ファイルサイズの上限を超えています") from exc
    except UnsupportedAudioError as exc:
        raise HTTPException(status_code=415, detail="対応していない音声形式です") from exc
    except EmptyAudioError as exc:
        raise HTTPException(status_code=400, detail="リクエスト内容を確認してください") from exc

    try:
        return PronunciationService(settings=settings).evaluate(
            reference_text,
            reference_audio,
            audio,
        )
    except ConfigurationError as exc:
        logger.error("Gemini configuration is invalid: %s", exc)
        raise HTTPException(
            status_code=503,
            detail="AI評価サービスを利用できません",
        ) from exc
    except GeminiUnavailableError as exc:
        raise HTTPException(
            status_code=503,
            detail="AI評価サービスを利用できません",
        ) from exc
    except (GeminiServiceError, InvalidEvaluationResponse) as exc:
        raise HTTPException(
            status_code=502,
            detail="AI評価サービスとの通信に失敗しました",
        ) from exc
