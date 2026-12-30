import pytest

from app.services.audio import AudioPayload
from app.services.transcription_service import (
    InvalidTranscriptionResponse,
    TranscriptionService,
)


class FakeGeminiService:
    def __init__(self, response: str):
        self.response = response
        self.prompt: str | None = None
        self.audio: bytes | None = None
        self.mime_type: str | None = None

    def generate_with_audio_text(
        self,
        prompt: str,
        audio: bytes,
        mime_type: str,
    ) -> str:
        self.prompt = prompt
        self.audio = audio
        self.mime_type = mime_type
        return self.response


def test_transcribe_returns_gemini_text_and_sends_audio() -> None:
    analyzer = FakeGeminiService("  This is the transcript.  ")
    service = TranscriptionService(analyzer=analyzer)

    result = service.transcribe(AudioPayload(b"audio", "audio/mp4"))

    assert result.text == "This is the transcript."
    assert result.saved_path == ""
    assert analyzer.audio == b"audio"
    assert analyzer.mime_type == "audio/mp4"
    assert "音声に実際に話された英語だけ" in analyzer.prompt
    assert "英文テキストだけ" in analyzer.prompt


def test_transcribe_rejects_empty_gemini_response() -> None:
    service = TranscriptionService(analyzer=FakeGeminiService(" \n "))

    with pytest.raises(InvalidTranscriptionResponse):
        service.transcribe(AudioPayload(b"audio", "audio/wav"))
