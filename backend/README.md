# Backend

FastAPI backend for the Shadowing App. The initial milestone starts with a health
check endpoint; pronunciation evaluation will be added in later phases.

## Requirements

- Python 3.11 or later
- A virtual environment is recommended

## Setup

From the repository root:

```bash
cd backend
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
cp .env.example .env
```

The health check does not require Gemini credentials. Add a valid `GEMINI_API_KEY`
and available `GEMINI_MODEL` to `.env` before checking the Gemini connection or
enabling pronunciation evaluation. Do not commit `.env`.

## Run

```bash
uvicorn app.main:app --reload
```

The API is available at `http://127.0.0.1:8000`. Interactive API documentation is
available at `http://127.0.0.1:8000/docs`.

Check the health endpoint:

```bash
curl http://127.0.0.1:8000/health
```

Expected response:

```json
{"status":"ok"}
```

## Check Gemini connection

With valid credentials and a model configured in `.env`, run:

```bash
python -m scripts.check_gemini
```

The script sends a short text prompt to Gemini and prints the response. It does
not upload or save audio.

## Audio support

The current service layer validates WAV (`audio/wav`), MP3 (`audio/mpeg`), and
M4A (`audio/mp4`) uploads against the configured `MAX_AUDIO_SIZE_MB` limit and
can send validated audio bytes to Gemini. The upload API route and structured
evaluation response are planned for later phases.

## Tests

```bash
pytest
```
