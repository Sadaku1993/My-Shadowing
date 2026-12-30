from pydantic import BaseModel, ConfigDict


class ReferenceProcessSegment(BaseModel):
    model_config = ConfigDict(extra="forbid")

    audio_filename: str
    text_filename: str
    start: float
    end: float
    reason: str
    text: str


class ReferenceProcessResponse(BaseModel):
    model_config = ConfigDict(extra="forbid")

    saved_directory: str
    source_filename: str
    segments: list[ReferenceProcessSegment]
