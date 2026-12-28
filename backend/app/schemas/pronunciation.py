from typing import Annotated

from pydantic import BaseModel, ConfigDict, Field

Score = Annotated[int | None, Field(strict=True, ge=0, le=100)]


class WordFeedback(BaseModel):
    model_config = ConfigDict(extra="forbid")

    word: str
    issue: str
    advice: str


class EvaluationContent(BaseModel):
    model_config = ConfigDict(extra="forbid")

    pronunciation_score: Score
    fluency_score: Score
    intonation_score: Score
    feedback: str
    word_feedback: list[WordFeedback]
    strengths: list[str]
    improvement_points: list[str]


class PronunciationResponse(EvaluationContent):
    overall_score: Score
