from typing import Annotated

from pydantic import BaseModel, ConfigDict, Field, model_validator

from app.prompts import get_sound_change_categories

Score = Annotated[int | None, Field(strict=True, ge=0, le=100)]


SoundChangeCategory = str


class FeedbackPoint(BaseModel):
    model_config = ConfigDict(extra="forbid")

    phrase: str
    category: SoundChangeCategory
    feedback: str
    advice: str | None = None

    @model_validator(mode="after")
    def validate_category(self) -> "FeedbackPoint":
        if self.category not in get_sound_change_categories():
            raise ValueError("category is not a configured sound-change category")
        return self


class EvaluationContent(BaseModel):
    model_config = ConfigDict(extra="forbid")

    pronunciation_score: Score
    fluency_score: Score
    intonation_score: Score
    feedback: str
    good_points: list[FeedbackPoint]
    development_points: list[FeedbackPoint]

    @model_validator(mode="after")
    def validate_feedback_advice(self) -> "EvaluationContent":
        if any(point.advice is not None for point in self.good_points):
            raise ValueError("good_points advice must be null")
        if any(point.advice is None or not point.advice.strip() for point in self.development_points):
            raise ValueError("development_points advice must be a non-empty string")
        return self


class PronunciationResponse(EvaluationContent):
    overall_score: Score
    script: str
