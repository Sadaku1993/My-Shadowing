import re
from pathlib import Path, PurePath

from app.schemas.reference_process import ReferenceProcessSegment
from app.services.audio import AudioPayload
from app.services.audio_splitter import AudioSplitService
from app.services.transcription_service import TranscriptionService


class ReferenceProcessService:
    _EXTENSIONS = {
        "audio/wav": ".wav",
        "audio/mpeg": ".mp3",
        "audio/mp4": ".m4a",
    }

    def __init__(
        self,
        split_service: AudioSplitService | None = None,
        transcription_service: TranscriptionService | None = None,
    ) -> None:
        self._split_service = split_service or AudioSplitService()
        self._transcription_service = (
            transcription_service or TranscriptionService()
        )

    def process(
        self,
        source_filename: str,
        audio: AudioPayload,
        output_directory: Path,
    ) -> list[ReferenceProcessSegment]:
        base_name = self._build_base_name(source_filename)
        split_results = self._split_service.split(
            audio,
            output_directory,
            filename_prefix=base_name,
        )
        results: list[ReferenceProcessSegment] = []
        for split_result in split_results:
            audio_path = output_directory / split_result.filename
            segment_audio = AudioPayload(
                data=audio_path.read_bytes(),
                mime_type=audio.mime_type,
            )
            text = self._transcription_service.transcribe(segment_audio).text
            text_filename = f"{base_name}_{split_result.filename.rsplit('_', 1)[-1].split('.', 1)[0]}.txt"
            (output_directory / text_filename).write_text(
                text,
                encoding="utf-8",
            )
            results.append(
                ReferenceProcessSegment(
                    audio_filename=split_result.filename,
                    text_filename=text_filename,
                    start=split_result.start,
                    end=split_result.end,
                    reason=split_result.reason,
                    text=text,
                )
            )
        return results

    @staticmethod
    def _build_base_name(source_filename: str) -> str:
        stem = PurePath(source_filename).stem
        base_name = re.sub(r"[^\w.-]+", "_", stem, flags=re.UNICODE).strip("._")
        return base_name or "reference_audio"
