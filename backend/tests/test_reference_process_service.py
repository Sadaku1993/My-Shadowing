from pathlib import Path

from app.schemas.audio_split import AudioSegmentResult
from app.schemas.transcription import TranscriptionResponse
from app.services.audio import AudioPayload
from app.services.reference_process_service import ReferenceProcessService


class FakeSplitService:
    def split(
        self,
        audio,
        output_directory,
        filename_prefix="segment",
    ):
        assert filename_prefix == "reference_audio"
        for index in (1, 2):
            filename = f"reference_audio_{index:03d}.mp3"
            (output_directory / filename).write_bytes(b"segment")
        return [
            AudioSegmentResult(
                filename="reference_audio_001.mp3",
                start=0,
                end=42,
                reason="段落の終わり",
            ),
            AudioSegmentResult(
                filename="reference_audio_002.mp3",
                start=42,
                end=88,
                reason="音声の最後",
            ),
        ]


class FakeTranscriptionService:
    def __init__(self):
        self.audios: list[AudioPayload] = []

    def transcribe(self, audio):
        self.audios.append(audio)
        return TranscriptionResponse(
            text=f"Transcript {len(self.audios)}",
            saved_path="",
        )


def test_process_splits_and_transcribes_each_segment(tmp_path: Path) -> None:
    transcription = FakeTranscriptionService()
    service = ReferenceProcessService(
        split_service=FakeSplitService(),
        transcription_service=transcription,
    )

    result = service.process(
        "reference_audio.mp3",
        AudioPayload(b"full audio", "audio/mpeg"),
        tmp_path,
    )

    assert [segment.audio_filename for segment in result] == [
        "reference_audio_001.mp3",
        "reference_audio_002.mp3",
    ]
    assert [segment.text_filename for segment in result] == [
        "reference_audio_001.txt",
        "reference_audio_002.txt",
    ]
    assert (tmp_path / "reference_audio_001.txt").read_text(encoding="utf-8") == (
        "Transcript 1"
    )
    assert (tmp_path / "reference_audio_002.txt").read_text(encoding="utf-8") == (
        "Transcript 2"
    )
    assert len(transcription.audios) == 2
    assert transcription.audios[0].data == b"segment"
