import json
import logging
import math
import subprocess
from pathlib import Path
from tempfile import TemporaryDirectory
from typing import Protocol

from app.prompts import load_audio_split_prompt
from app.schemas.audio_split import AudioSegmentResult
from app.services.audio import AudioPayload
from app.services.gemini import GeminiService

logger = logging.getLogger(__name__)


class SplitAnalyzer(Protocol):
    def generate_with_audio(
        self,
        prompt: str,
        audio: bytes,
        mime_type: str,
    ) -> str:
        ...


class InvalidSplitResponse(Exception):
    """Raised when Gemini returns invalid split boundaries."""


class AudioSplitDependencyError(Exception):
    """Raised when ffmpeg or ffprobe is unavailable."""


class AudioSplitService:
    _EXTENSIONS = {
        "audio/wav": ".wav",
        "audio/mpeg": ".mp3",
        "audio/mp4": ".m4a",
    }

    def __init__(self, analyzer: SplitAnalyzer | None = None) -> None:
        self._analyzer = analyzer or GeminiService()

    def split(
        self,
        audio: AudioPayload,
        output_directory: Path,
        filename_prefix: str = "segment",
    ) -> list[AudioSegmentResult]:
        extension = self._EXTENSIONS[audio.mime_type]
        with TemporaryDirectory() as temp_directory:
            input_path = Path(temp_directory) / f"input{extension}"
            input_path.write_bytes(audio.data)
            duration = self._probe_duration(input_path)
            boundaries = self._get_boundaries(audio, duration)
            output_directory.mkdir(parents=True, exist_ok=True)
            results: list[AudioSegmentResult] = []
            for index, (start, end, reason) in enumerate(boundaries, start=1):
                filename = f"{filename_prefix}_{index:03d}{extension}"
                output_path = output_directory / filename
                self._split_with_ffmpeg(input_path, output_path, start, end)
                results.append(
                    AudioSegmentResult(
                        filename=filename,
                        start=start,
                        end=end,
                        reason=reason,
                    )
                )
            return results

    def _get_boundaries(
        self,
        audio: AudioPayload,
        duration: float,
    ) -> list[tuple[float, float, str]]:
        if duration <= 60:
            return [(0.0, duration, "音声が60秒以下のため1区間として保存")]

        response_text = self._analyzer.generate_with_audio(
            load_audio_split_prompt(duration),
            audio.data,
            audio.mime_type,
        )
        try:
            response_data = json.loads(response_text)
            segments = response_data["segments"]
        except (json.JSONDecodeError, KeyError, TypeError) as exc:
            logger.error("Gemini split response was invalid JSON: %s", response_text)
            raise InvalidSplitResponse("Gemini returned invalid split JSON") from exc

        boundaries: list[tuple[float, float, str]] = []
        for segment in segments:
            try:
                start = float(segment["start"])
                end = float(segment["end"])
                reason = str(segment["reason"]).strip()
            except (KeyError, TypeError, ValueError) as exc:
                logger.error("Gemini split response had invalid data: %s", response_text)
                raise InvalidSplitResponse("Gemini returned invalid split data") from exc
            if (
                not math.isfinite(start)
                or not math.isfinite(end)
                or start < 0
                or end <= start
                or not reason
            ):
                logger.error("Gemini split response had invalid bounds: %s", response_text)
                raise InvalidSplitResponse("Gemini returned invalid split data")
            boundaries.append((start, end, reason))

        if not boundaries or boundaries[0][0] != 0 or boundaries[-1][1] > duration + 0.1:
            logger.error("Gemini split did not cover the audio: %s", response_text)
            raise InvalidSplitResponse("Gemini split does not cover the audio")
        for index, (start, end, _) in enumerate(boundaries):
            if index > 0 and start != boundaries[index - 1][1]:
                logger.error("Gemini split had a gap or overlap: %s", response_text)
                raise InvalidSplitResponse("Gemini split contains a gap or overlap")
            segment_length = end - start
            is_last = index == len(boundaries) - 1
            if segment_length > 60.1 or (not is_last and segment_length < 29.9):
                logger.error("Gemini split violated length limits: %s", response_text)
                raise InvalidSplitResponse("Gemini split violates 30-60 second limits")
        if abs(boundaries[-1][1] - duration) > 0.1:
            logger.error("Gemini split did not reach the audio end: %s", response_text)
            raise InvalidSplitResponse("Gemini split does not reach the audio end")
        return boundaries

    @staticmethod
    def _probe_duration(input_path: Path) -> float:
        try:
            result = subprocess.run(
                [
                    "ffprobe",
                    "-v",
                    "error",
                    "-show_entries",
                    "format=duration",
                    "-of",
                    "default=nw=1:nk=1",
                    str(input_path),
                ],
                check=True,
                capture_output=True,
                text=True,
            )
            duration = float(result.stdout.strip())
        except FileNotFoundError as exc:
            raise AudioSplitDependencyError("ffprobe is unavailable") from exc
        except (subprocess.CalledProcessError, ValueError) as exc:
            raise AudioSplitDependencyError("ffprobe could not read the audio") from exc
        if duration <= 0:
            raise AudioSplitDependencyError("ffprobe returned an invalid duration")
        return duration

    @staticmethod
    def _split_with_ffmpeg(
        input_path: Path,
        output_path: Path,
        start: float,
        end: float,
    ) -> None:
        try:
            subprocess.run(
                [
                    "ffmpeg",
                    "-y",
                    "-ss",
                    str(start),
                    "-i",
                    str(input_path),
                    "-t",
                    str(end - start),
                    "-map",
                    "0:a:0",
                    "-c:a",
                    "copy",
                    "-avoid_negative_ts",
                    "make_zero",
                    str(output_path),
                ],
                check=True,
                capture_output=True,
            )
        except FileNotFoundError as exc:
            raise AudioSplitDependencyError("ffmpeg is unavailable") from exc
        except subprocess.CalledProcessError as exc:
            logger.error("ffmpeg split failed: %s", exc.stderr.decode(errors="replace"))
            raise AudioSplitDependencyError("ffmpeg could not split the audio") from exc
