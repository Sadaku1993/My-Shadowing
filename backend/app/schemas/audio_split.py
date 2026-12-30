from pydantic import BaseModel, ConfigDict


class AudioSegmentResult(BaseModel):
    model_config = ConfigDict(extra="forbid")

    filename: str
    start: float
    end: float
    reason: str


class AudioSplitResponse(BaseModel):
    model_config = ConfigDict(extra="forbid")

    saved_directory: str
    segments: list[AudioSegmentResult]
