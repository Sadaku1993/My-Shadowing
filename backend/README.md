# Backend

FastAPI backend for the Shadowing App. It provides a health check and an
AI-assisted pronunciation evaluation endpoint.

## Requirements

- Python 3.11 or later
- A virtual environment is recommended

## Setup

From the repository root:

Linux/macOS:

```bash
cd backend
python3 -m venv .venv
source .venv/bin/activate
python -m pip install -r requirements.txt
cp .env.example .env
```

Windows (PowerShell):

```powershell
cd backend
python3 -m venv .venv
.\.venv\Scripts\Activate.ps1
python -m pip install -r requirements.txt
Copy-Item .env.example .env
```

If PowerShell blocks script execution, allow activation scripts for the current
user and then activate the environment:

```powershell
Set-ExecutionPolicy -Scope CurrentUser RemoteSigned
.\.venv\Scripts\Activate.ps1
```

To leave the virtual environment:

```text
deactivate
```

The health check does not require Gemini credentials. Add a valid `GEMINI_API_KEY`
and available `GEMINI_MODEL` to `.env` before checking the Gemini connection or
enabling pronunciation evaluation. Do not commit `.env`.

The reference text and native reference audio are supplied with each request.
They are not configured in `.env`.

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
|`reference_audio_file`|file|Yes|Native reference WAV, MP3, or M4A audio|
|`audio_file`|file|Yes|Submitted WAV, MP3, or M4A audio|

Example:

```bash
curl -X POST http://127.0.0.1:8000/api/v1/pronunciation/evaluate \
  -F "reference_text=$(cat test_audio/reference.txt)" \
  -F 'reference_audio_file=@test_audio/correct_audio.mp3;type=audio/mpeg' \
  -F 'audio_file=@test_audio/recording.m4a;type=audio/mp4'
```

The JSON response contains an overall score, pronunciation/fluency/intonation
scores, Japanese feedback, word-level feedback, strengths, and improvement
points. Scores are integers from 0 to 100 or `null` when the audio is not
sufficient to assess that item. The overall score reweights the available
pronunciation (50%), fluency (30%), and intonation (20%) scores.

When evaluating, the backend compares the submitted audio with the native
reference audio and uses the reference text supplied in the same request.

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

Test audio files are stored in `test_audio/`. They are provided for manual API
requests and are not directly referenced by the current automated test suite.

- `test_audio/correct_audio.mp3`: ElevenLabs reference pronunciation
- `test_audio/recording.m4a`: synthetic test recording
- `test_audio/recording.wav`: synthetic test recording in WAV format
- `test_audio/reference.txt`: reference text

Run the automated test suite from the `backend/` directory after activating
the virtual environment:

```bash
cd backend
python -m pytest
```

`pytest` is the test runner listed in `requirements.txt`. The suite in
`tests/` checks health responses, audio validation, Gemini API request handling,
pronunciation scoring, and error handling without requiring a live Gemini call.

## 日本語

Shadowing App の FastAPI バックエンドです。ヘルスチェックと、AIによる発音評価APIを提供します。

### 必要環境

- Python 3.11以上
- 仮想環境の利用を推奨

### セットアップ

リポジトリのルートから実行します。

Linux/macOS:

```bash
cd backend
python3 -m venv .venv
source .venv/bin/activate
python -m pip install -r requirements.txt
cp .env.example .env
```

Windows（PowerShell）:

```powershell
cd backend
python3 -m venv .venv
.\.venv\Scripts\Activate.ps1
python -m pip install -r requirements.txt
Copy-Item .env.example .env
```

PowerShellでスクリプト実行が禁止される場合は、現在のユーザーに対して
スクリプトの実行を許可してから仮想環境を有効化します。

```powershell
Set-ExecutionPolicy -Scope CurrentUser RemoteSigned
.\.venv\Scripts\Activate.ps1
```

仮想環境を終了する場合:

```text
deactivate
```

ヘルスチェックにGeminiの認証情報は不要です。Gemini接続確認や発音評価を行う前に、`.env` に有効な `GEMINI_API_KEY` と利用可能な `GEMINI_MODEL` を設定してください。`.env` はGitHubへコミットしないでください。

お手本テキストとネイティブ音声はリクエストごとに指定します。
`.env`で設定する必要はありません。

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
|`reference_audio_file`|ファイル|はい|ネイティブ正解音声（WAV、MP3、またはM4A）|
|`audio_file`|ファイル|はい|提出音声（WAV、MP3、またはM4A）|

呼び出し例:

```bash
curl -X POST http://127.0.0.1:8000/api/v1/pronunciation/evaluate \
  -F "reference_text=$(cat test_audio/reference.txt)" \
  -F 'reference_audio_file=@test_audio/correct_audio.mp3;type=audio/mpeg' \
  -F 'audio_file=@test_audio/recording.m4a;type=audio/mp4'
```

JSONレスポンスには、総合スコア、発音・流暢さ・イントネーションのスコア、日本語のフィードバック、単語ごとのフィードバック、良かった点、改善点が含まれます。音声から十分に評価できない項目のスコアは `null` になります。スコアは0〜100の整数です。総合スコアは、評価可能な項目だけを対象に発音50%、流暢さ30%、イントネーション20%の重みを再計算して算出します。

評価時は、同じリクエストで指定されたネイティブ正解音声と提出音声を比較し、お手本テキストを補助資料として使用します。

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

`test_audio/` の音声は手動API確認用であり、現在の自動テストからは直接参照されません。

仮想環境を有効化した状態で `backend/` ディレクトリから自動テストを実行します。

```bash
cd backend
python -m pytest
```

`pytest` は `requirements.txt` に記載されたテストランナーです。`tests/`
ディレクトリでは、ヘルスチェック、音声検証、Gemini APIリクエスト処理、
発音スコア、エラー処理を検証します。Geminiへの実接続は不要です。
