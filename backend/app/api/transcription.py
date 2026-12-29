import logging

from fastapi import APIRouter, File, HTTPException, UploadFile

from app.core.config import ConfigurationError, get_settings
from app.schemas.transcription import TranscriptionResponse
from app.services.audio import (
    AudioTooLargeError,
    EmptyAudioError,
    UnsupportedAudioError,
    validate_audio_upload,
)
from app.services.gemini import GeminiServiceError, GeminiUnavailableError
from app.services.transcription_service import (
    InvalidTranscriptionResponse,
    TranscriptionService,
)

router = APIRouter(prefix="/api/v1/transcription", tags=["transcription"])
logger = logging.getLogger(__name__)


@router.post("/create", response_model=TranscriptionResponse)
async def create_transcription(
    audio_file: UploadFile = File(...),
) -> TranscriptionResponse:
    try:
        settings = get_settings()
    except ConfigurationError as exc:
        logger.error("Backend configuration is invalid: %s", exc)
        raise HTTPException(
            status_code=503,
            detail="AI文字起こしサービスを利用できません",
        ) from exc

    max_size_bytes = settings.max_audio_size_mb * 1024 * 1024
    try:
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
        raise HTTPException(status_code=400, detail="音声が空です") from exc

    try:
        return TranscriptionService(settings=settings).transcribe(audio)
    except ConfigurationError as exc:
        logger.error("Gemini configuration is invalid: %s", exc)
        raise HTTPException(
            status_code=503,
            detail="AI文字起こしサービスを利用できません",
        ) from exc
    except GeminiUnavailableError as exc:
        raise HTTPException(
            status_code=503,
            detail="AI文字起こしサービスを利用できません",
        ) from exc
    except (GeminiServiceError, InvalidTranscriptionResponse) as exc:
        raise HTTPException(
            status_code=502,
            detail="AI文字起こしサービスとの通信に失敗しました",
        ) from exc
