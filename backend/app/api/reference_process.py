import logging
from pathlib import Path

from fastapi import APIRouter, File, Form, HTTPException, UploadFile
from fastapi.responses import FileResponse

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
from app.services.reference_process_store import (
    cleanup_expired,
    create_process_directory,
    delete_process,
    load_manifest,
    save_manifest,
)
from app.services.transcription_service import InvalidTranscriptionResponse

router = APIRouter(prefix="/api/v1/reference", tags=["reference"])
logger = logging.getLogger(__name__)


@router.post("/process", response_model=ReferenceProcessResponse)
async def process_reference_audio(
    output_directory: str | None = Form(default=None),
    audio_file: UploadFile = File(...),
) -> ReferenceProcessResponse:
    if output_directory is not None and not output_directory.strip():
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
        process_id, directory, temporary = create_process_directory(output_directory)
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

    segment_data = []
    response_segments = []
    for index, segment in enumerate(segments, start=1):
        segment_data.append({
            "segment_index": index,
            "audio_filename": segment.audio_filename,
            "text_filename": segment.text_filename,
            "start": segment.start,
            "end": segment.end,
            "reason": segment.reason,
            "text": segment.text,
        })
        response_segments.append({
            **segment.model_dump(),
            "segment_index": index,
            "audio_download_url": (
                f"/api/v1/reference/process/{process_id}/segments/{index}/audio"
            ),
        })
    expires_at = save_manifest(
        process_id,
        directory,
        temporary,
        audio_file.filename or "reference_audio.mp3",
        segment_data,
    )
    return ReferenceProcessResponse(
        saved_directory=str(directory),
        source_filename=audio_file.filename or "reference_audio.mp3",
        process_id=process_id,
        expires_at=expires_at.isoformat(),
        segments=response_segments,
    )


@router.get("/process/{process_id}/segments/{segment_index}/audio")
async def download_segment_audio(
    process_id: str,
    segment_index: int,
) -> FileResponse:
    cleanup_expired()
    manifest = load_manifest(process_id)
    if manifest is None:
        raise HTTPException(status_code=404, detail="処理結果が見つかりません")
    segment = next(
        (item for item in manifest["segments"]
         if item["segment_index"] == segment_index),
        None,
    )
    if segment is None:
        raise HTTPException(status_code=404, detail="分割音声が見つかりません")
    directory = Path(manifest["directory"])
    audio_path = directory / segment["audio_filename"]
    if not audio_path.is_file():
        raise HTTPException(status_code=404, detail="分割音声が見つかりません")
    return FileResponse(audio_path, filename=segment["audio_filename"])


@router.delete("/process/{process_id}")
async def delete_reference_process(process_id: str) -> dict[str, bool]:
    deleted = delete_process(process_id)
    if not deleted:
        raise HTTPException(status_code=404, detail="処理結果が見つかりません")
    return {"deleted": True}
