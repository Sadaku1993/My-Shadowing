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
python -m pip install -r requirements.txt
cp .env.example .env
```

The health check does not require Gemini credentials. Add a valid `GEMINI_API_KEY`
and available `GEMINI_MODEL` to `.env` before checking the Gemini connection or
enabling pronunciation evaluation. Do not commit `.env`.

Native reference and text assets can be configured with:

- `NATIVE_REFERENCE_AUDIO_PATH`: native reference audio file
- `REFERENCE_TEXT_PATH`: reference text file

Relative paths are resolved from the `backend/` directory. The defaults are
`test_audio/correct_audio.mp3` and `test_audio/reference.txt`.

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
  -F "reference_text=$(cat test_audio/reference.txt)" \
  -F 'audio_file=@test_audio/recording.m4a;type=audio/mp4'
```

The JSON response contains an overall score, pronunciation/fluency/intonation
scores, Japanese feedback, word-level feedback, strengths, and improvement
points. Scores are integers from 0 to 100 or `null` when the audio is not
sufficient to assess that item. The overall score reweights the available
pronunciation (50%), fluency (30%), and intonation (20%) scores.

When evaluating, the backend resolves `NATIVE_REFERENCE_AUDIO_PATH` and
`REFERENCE_TEXT_PATH`, then compares the submitted audio with the configured
native reference first and the configured text reference second.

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

Test audio files are stored in `test_audio/`.

- `test_audio/correct_audio.mp3`: ElevenLabs reference pronunciation
- `test_audio/recording.m4a`: synthetic test recording
- `test_audio/recording.wav`: synthetic test recording in WAV format
- `test_audio/reference.txt`: reference text

```bash
pytest
```

## 日本語

Shadowing App の FastAPI バックエンドです。ヘルスチェックと、AIによる発音評価APIを提供します。

### 必要環境

- Python 3.11以上
- 仮想環境の利用を推奨

### セットアップ

リポジトリのルートから実行します。

```bash
cd backend
python3 -m venv .venv
source .venv/bin/activate
python -m pip install -r requirements.txt
cp .env.example .env
```

ヘルスチェックにGeminiの認証情報は不要です。Gemini接続確認や発音評価を行う前に、`.env` に有効な `GEMINI_API_KEY` と利用可能な `GEMINI_MODEL` を設定してください。`.env` はGitHubへコミットしないでください。

ネイティブ音声とテキスト参照は次の設定で指定できます。

- `NATIVE_REFERENCE_AUDIO_PATH`: ネイティブ音声ファイル
- `REFERENCE_TEXT_PATH`: お手本テキストファイル

相対パスは `backend/` ディレクトリを基準に解決します。デフォルトは
`test_audio/correct_audio.mp3` と `test_audio/reference.txt` です。

### サーバーの起動

```bash
uvicorn app.main:app --reload
```

APIは `http://127.0.0.1:8000` で利用できます。対話形式のAPIドキュメントは `http://127.0.0.1:8000/docs` で確認できます。

ヘルスチェック:

```bash
curl http://127.0.0.1:8000/health
```

期待されるレスポンス:

```json
{"status":"ok"}
```

### Gemini接続確認

`.env` に有効な認証情報とモデル名を設定したうえで、次を実行します。

```bash
python -m scripts.check_gemini
```

Geminiへ短いテキストプロンプトを送り、応答を表示します。音声のアップロードや保存は行いません。

### 発音評価API

`POST /api/v1/pronunciation/evaluate` は `multipart/form-data` を受け付けます。

|フィールド|型|必須|説明|
|---|---|---|---|
|`reference_text`|文字列|はい|お手本となる英文|
|`audio_file`|ファイル|はい|WAV、MP3、またはM4A音声|

呼び出し例:

```bash
curl -X POST http://127.0.0.1:8000/api/v1/pronunciation/evaluate \
  -F "reference_text=$(cat test_audio/reference.txt)" \
  -F 'audio_file=@test_audio/recording.m4a;type=audio/mp4'
```

JSONレスポンスには、総合スコア、発音・流暢さ・イントネーションのスコア、日本語のフィードバック、単語ごとのフィードバック、良かった点、改善点が含まれます。音声から十分に評価できない項目のスコアは `null` になります。スコアは0〜100の整数です。総合スコアは、評価可能な項目だけを対象に発音50%、流暢さ30%、イントネーション20%の重みを再計算して算出します。

評価時は、`NATIVE_REFERENCE_AUDIO_PATH` と `REFERENCE_TEXT_PATH` を読み込み、提出音声をネイティブ音声と優先的に比較し、テキストを補助的に使用します。

|HTTPステータス|意味|
|---|---|
|400|リクエストが不正、または音声が空|
|413|音声ファイルが設定上限を超過|
|415|非対応、または拡張子とMIMEタイプが不一致|
|422|必須のmultipartフィールドが不足|
|502|Geminiへのリクエストまたはレスポンス処理に失敗|
|503|Geminiが利用不可、レート制限中、または未設定|

音声は `MAX_AUDIO_SIZE_MB` の上限に従って検証され、リクエスト処理後にアプリケーションで保持しません。multipart処理中、フレームワークが一時的にファイルをディスクへ退避する場合があります。現在のM4AのMIMEタイプ設定（`audio/mp4`）は暫定であり、Gemini APIへの実接続で確認してください。

### テスト

テスト用の音声データは `test_audio/` に配置します。

- `test_audio/correct_audio.mp3`: ElevenLabsによる正解発音
- `test_audio/recording.m4a`: 合成テスト音声
- `test_audio/recording.wav`: WAV形式の合成テスト音声
- `test_audio/reference.txt`: お手本英文

```bash
pytest
```
