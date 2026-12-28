from dataclasses import dataclass
from pathlib import PurePath


class AudioValidationError(Exception):
    """Base class for invalid audio upload data."""


class UnsupportedAudioError(AudioValidationError):
    """Raised when an audio extension or MIME type is unsupported."""


class AudioTooLargeError(AudioValidationError):
    """Raised when an audio upload exceeds the configured size limit."""


class EmptyAudioError(AudioValidationError):
    """Raised when an audio upload contains no data."""


@dataclass(frozen=True)
class AudioPayload:
    data: bytes
    mime_type: str


_SUPPORTED_AUDIO = {
    ".wav": ({"audio/wav", "audio/x-wav", "audio/wave"}, "audio/wav"),
    ".mp3": ({"audio/mpeg", "audio/mp3"}, "audio/mpeg"),
    ".m4a": ({"audio/mp4", "audio/x-m4a"}, "audio/mp4"),
}


def validate_audio_upload(
    filename: str | None,
    content_type: str | None,
    data: bytes,
    max_size_mb: int,
) -> AudioPayload:
    if len(data) > max_size_mb * 1024 * 1024:
        raise AudioTooLargeError("Audio file exceeds the configured size limit")
    if not data:
        raise EmptyAudioError("Audio file is empty")
    if not filename:
        raise UnsupportedAudioError("Audio filename is missing")

    extension = PurePath(filename).suffix.lower()
    supported = _SUPPORTED_AUDIO.get(extension)
    if supported is None:
        raise UnsupportedAudioError("Audio file format is not supported")

    accepted_mime_types, canonical_mime_type = supported
    normalized_mime_type = (content_type or "").split(";", maxsplit=1)[0].strip().lower()
    if normalized_mime_type not in accepted_mime_types:
        raise UnsupportedAudioError("Audio MIME type does not match a supported format")

    return AudioPayload(data=data, mime_type=canonical_mime_type)
