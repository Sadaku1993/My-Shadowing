from fastapi import FastAPI

from app.api.audio_split import router as audio_split_router
from app.api.pronunciation import router as pronunciation_router
from app.api.reference_process import router as reference_process_router
from app.api.transcription import router as transcription_router

app = FastAPI(title="Shadowing App Backend")
app.include_router(audio_split_router)
app.include_router(pronunciation_router)
app.include_router(reference_process_router)
app.include_router(transcription_router)


@app.get("/health")
def health_check() -> dict[str, str]:
    return {"status": "ok"}
