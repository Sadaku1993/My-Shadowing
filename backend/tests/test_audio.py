import pytest

from app.services.audio import (
    AudioTooLargeError,
    EmptyAudioError,
    UnsupportedAudioError,
    validate_audio_upload,
)


@pytest.mark.parametrize(
    ("filename", "content_type", "expected_mime_type"),
    [
        ("sample.wav", "audio/wav", "audio/wav"),
        ("sample.mp3", "audio/mpeg", "audio/mpeg"),
        ("sample.m4a", "audio/mp4", "audio/mp4"),
    ],
)
def test_validate_audio_upload_accepts_supported_formats(
    filename: str,
    content_type: str,
    expected_mime_type: str,
) -> None:
    result = validate_audio_upload(filename, content_type, b"audio", max_size_mb=1)

    assert result.data == b"audio"
    assert result.mime_type == expected_mime_type


def test_validate_audio_upload_rejects_mime_type_mismatch() -> None:
    with pytest.raises(UnsupportedAudioError, match="MIME"):
        validate_audio_upload("sample.wav", "audio/mpeg", b"audio", max_size_mb=1)


def test_validate_audio_upload_rejects_unsupported_extension() -> None:
    with pytest.raises(UnsupportedAudioError, match="format"):
        validate_audio_upload("sample.ogg", "audio/ogg", b"audio", max_size_mb=1)


def test_validate_audio_upload_rejects_file_over_limit() -> None:
    with pytest.raises(AudioTooLargeError):
        validate_audio_upload(
            "sample.wav",
            "audio/wav",
            b"x" * (1024 * 1024 + 1),
            max_size_mb=1,
        )


def test_validate_audio_upload_rejects_empty_file() -> None:
    with pytest.raises(EmptyAudioError):
        validate_audio_upload("sample.wav", "audio/wav", b"", max_size_mb=1)
