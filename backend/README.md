# Backend

FastAPI backend for the Shadowing App. It provides a health check and an
AI-assisted pronunciation evaluation endpoint.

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

## Pronunciation evaluation API

`POST /api/v1/pronunciation/evaluate` accepts `multipart/form-data`:

|Field|Type|Required|Description|
|---|---|---|---|
|`reference_text`|string|Yes|The English reference sentence|
|`audio_file`|file|Yes|WAV, MP3, or M4A audio|

Example:

```bash
curl -X POST http://127.0.0.1:8000/api/v1/pronunciation/evaluate \
  -F 'reference_text=I would like to improve my English speaking skills.' \
  -F 'audio_file=@recording.m4a;type=audio/mp4'
```

The JSON response contains an overall score, pronunciation/fluency/intonation
scores, Japanese feedback, word-level feedback, strengths, and improvement
points. Scores are integers from 0 to 100 or `null` when the audio is not
sufficient to assess that item. The overall score reweights the available
pronunciation (50%), fluency (30%), and intonation (20%) scores.

|Status|Meaning|
|---|---|
|400|Invalid request or empty audio|
|413|Audio exceeds the configured size limit|
|415|Unsupported or mismatched audio format/MIME type|
|422|Required multipart field is missing|
|502|Gemini request or response processing failed|
|503|Gemini is unavailable, rate limited, or not configured|

Uploads are validated against the `MAX_AUDIO_SIZE_MB` limit and are not retained
by the application after the request. The multipart framework may temporarily
spool uploads while parsing a request. The current M4A MIME mapping
(`audio/mp4`) is provisional and should be confirmed with a live Gemini API
request.

## Tests

```bash
pytest
```
