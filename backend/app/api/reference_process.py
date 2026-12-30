import logging
from pathlib import Path

from fastapi import APIRouter, File, Form, HTTPException, UploadFile

from app.core.config import ConfigurationError, get_settings
from app.schemas.reference_process import ReferenceProcessResponse
from app.services.audio import (
    AudioTooLargeError,
    EmptyAudioError,
    UnsupportedAudioError,
    validate_audio_upload,
)
from app.services.audio_splitter import (
    AudioSplitDependencyError,
    InvalidSplitResponse,
)
from app.services.gemini import GeminiServiceError, GeminiUnavailableError
from app.services.reference_process_service import ReferenceProcessService
from app.services.transcription_service import InvalidTranscriptionResponse

router = APIRouter(prefix="/api/v1/reference", tags=["reference"])
logger = logging.getLogger(__name__)


@router.post("/process", response_model=ReferenceProcessResponse)
async def process_reference_audio(
    output_directory: str = Form(...),
    audio_file: UploadFile = File(...),
) -> ReferenceProcessResponse:
    if not output_directory.strip():
        raise HTTPException(status_code=400, detail="保存先フォルダを指定してください")

    try:
        settings = get_settings()
    except ConfigurationError as exc:
        logger.error("Backend configuration is invalid: %s", exc)
        raise HTTPException(status_code=503, detail="正解音声処理サービスを利用できません") from exc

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
        directory = Path(output_directory).expanduser().resolve()
        segments = ReferenceProcessService().process(
            audio_file.filename or "reference_audio.mp3",
            audio,
            directory,
        )
    except ConfigurationError as exc:
        logger.error("Gemini configuration is invalid: %s", exc)
        raise HTTPException(status_code=503, detail="正解音声処理サービスを利用できません") from exc
    except GeminiUnavailableError as exc:
        raise HTTPException(status_code=503, detail="正解音声処理サービスを利用できません") from exc
    except (
        GeminiServiceError,
        InvalidSplitResponse,
        InvalidTranscriptionResponse,
    ) as exc:
        raise HTTPException(status_code=502, detail="正解音声処理サービスとの通信に失敗しました") from exc
    except AudioSplitDependencyError as exc:
        logger.error("Audio split dependency failed: %s", exc)
        raise HTTPException(status_code=500, detail="音声分割処理に失敗しました") from exc
    except (OSError, ValueError) as exc:
        logger.error("Reference process output failed: %s", exc)
        raise HTTPException(status_code=500, detail="正解音声処理結果の保存に失敗しました") from exc

    return ReferenceProcessResponse(
        saved_directory=str(directory),
        source_filename=audio_file.filename or "reference_audio.mp3",
        segments=segments,
    )
