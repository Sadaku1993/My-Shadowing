import logging
from pathlib import Path

from fastapi import APIRouter, File, Form, HTTPException, UploadFile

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
_TRANSCRIPTION_FILENAME = "reference_text.txt"


@router.post("/create", response_model=TranscriptionResponse)
async def create_transcription(
    output_directory: str = Form(...),
    output_filename: str | None = Form(default=None),
    audio_file: UploadFile = File(...),
) -> TranscriptionResponse:
    if not output_directory.strip():
        raise HTTPException(
            status_code=400,
            detail="保存先フォルダを指定してください",
        )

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
        response = TranscriptionService(settings=settings).transcribe(audio)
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

    try:
        output = Path(output_directory).expanduser()
        if output.suffix.lower() == ".txt":
            if output_filename:
                raise HTTPException(
                    status_code=400,
                    detail="ファイルパスとファイル名を同時に指定できません",
                )
            saved_path = output.resolve()
        else:
            filename = (output_filename or _TRANSCRIPTION_FILENAME).strip()
            if not filename:
                filename = _TRANSCRIPTION_FILENAME
            if Path(filename).name != filename:
                raise HTTPException(
                    status_code=400,
                    detail="ファイル名にはフォルダパスを含められません",
                )
            output.mkdir(parents=True, exist_ok=True)
            saved_path = (output / filename).resolve()
        saved_path.parent.mkdir(parents=True, exist_ok=True)
        saved_path.write_text(response.text, encoding="utf-8")
    except (OSError, ValueError) as exc:
        logger.error("Failed to save transcription text: %s", exc)
        raise HTTPException(
            status_code=500,
            detail="文字起こしテキストの保存に失敗しました",
        ) from exc

    return TranscriptionResponse(
        text=response.text,
        saved_path=str(saved_path),
    )
