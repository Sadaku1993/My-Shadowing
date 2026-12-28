from fastapi import FastAPI

from app.api.pronunciation import router as pronunciation_router

app = FastAPI(title="Shadowing App Backend")
app.include_router(pronunciation_router)


@app.get("/health")
def health_check() -> dict[str, str]:
    return {"status": "ok"}
