# Backend

Shadowing App の FastAPI バックエンドです。ヘルスチェック、AIによる発音評価API、
学習教材追加用の音声文字起こしAPIを提供します。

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

### 添削観点の設定

発音評価の添削観点・例・フィードバック優先順位・JSON出力指示は、
`app/prompts/pronunciation_evaluation.md`を正本として管理します。
詳細な設定方法、カテゴリ追加手順、例・優先順位・JSON出力の変更方法は、
[app/prompts/README.md](app/prompts/README.md)を参照してください。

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

Linux/macOSの呼び出し例:

```bash
curl -X POST http://127.0.0.1:8000/api/v1/pronunciation/evaluate \
  -F "reference_text=$(cat test_audio/reference_text.txt)" \
  -F 'reference_audio_file=@test_audio/reference_pronunciation.mp3;type=audio/mpeg' \
  -F 'audio_file=@test_audio/synthetic_recording.m4a;type=audio/mp4'
```

Windows PowerShellの呼び出し例:

```powershell
curl.exe -X POST "http://127.0.0.1:8000/api/v1/pronunciation/evaluate" `
  -F "reference_text=$(Get-Content -Raw .\test_audio\reference_text.txt)" `
  -F "reference_audio_file=@.\test_audio\reference_pronunciation.mp3;type=audio/mpeg" `
  -F "audio_file=@.\test_audio\synthetic_recording.m4a;type=audio/mp4"
```

Windows PowerShellでは、`curl` は `Invoke-WebRequest` のエイリアスであり、
curlの `-X` や `-F` を受け付けません。`curl.exe` を明示的に実行してください。
PowerShellの行継続はバックスラッシュ（`\`）ではなくバックティック（`）を使用します。

JSONレスポンスには、総合スコア、発音・流暢さ・イントネーションのスコア、日本語の全体フィードバック、お手本スクリプト、Good Point、Development Pointが含まれます。Good/Development Pointは対象フレーズ、分類（`連結`、`消失`、`フラップのT`、`弱系`、`正解音声との差`）、日本語フィードバック、改善アドバイスを持ちます。音声から十分に評価できない項目のスコアは `null` になります。スコアは0〜100の整数です。総合スコアは、評価可能な項目だけを対象に発音50%、流暢さ30%、イントネーション20%の重みを再計算して算出します。

評価時は、同じリクエストで指定されたネイティブ正解音声と提出音声を比較し、お手本テキストを補助資料として使用します。添削の優先順位は、連結・消失・フラップのT・弱系の4つの音の変化を先に確認し、その後にネイティブ正解音声と提出音声が特に乖離している箇所を比較します。Good/Development Pointとしてフィードバックする対象は、この優先順位に従います。`script`はリクエストで指定されたお手本英文をそのまま返します。

|HTTPステータス|意味|
|---|---|
|400|リクエストが不正、または音声が空|
|413|音声ファイルが設定上限を超過|
|415|非対応、または拡張子とMIMEタイプが不一致|
|422|必須のmultipartフィールドが不足|
|502|Geminiへのリクエストまたはレスポンス処理に失敗|
|503|Geminiが利用不可、レート制限中、または未設定|

音声は `MAX_AUDIO_SIZE_MB` の上限に従って検証され、リクエスト処理後にアプリケーションで保持しません。multipart処理中、フレームワークが一時的にファイルをディスクへ退避する場合があります。現在のM4AのMIMEタイプ設定（`audio/mp4`）は暫定であり、Gemini APIへの実接続で確認してください。

### 学習教材追加用・音声文字起こしAPI

`POST /api/v1/transcription/create` は、SC-007の音声アップロードから英文テキストを作成するための独立APIです。
発音評価APIとは別のルーター・サービス・スキーマ・プロンプトを使用します。

`multipart/form-data` の `audio_file` フィールドに、WAV / MP3 / M4Aの音声を指定します。
Geminiが音声内容を聞き、英文テキストだけを返します。レスポンスは `{"text":"..."}`です。
音声が空、形式不正、上限超過の場合は、発音評価APIと同じ音声検証ルールでエラーになります。

### テスト

テスト用の音声データは `test_audio/` に配置します。

- `test_audio/reference_pronunciation.mp3`: 正解音声
- `test_audio/synthetic_recording.m4a`: 合成テスト音声
- `test_audio/synthetic_recording.wav`: WAV形式の合成テスト音声
- `test_audio/reference_text.txt`: お手本英文

`test_audio/` の音声は手動API確認用であり、現在の自動テストからは直接参照されません。

仮想環境を有効化した状態で `backend/` ディレクトリから自動テストを実行します。

```bash
cd backend
python -m pytest
```

`pytest` は `requirements.txt` に記載されたテストランナーです。`tests/`
ディレクトリでは、ヘルスチェック、音声検証、Gemini APIリクエスト処理、
発音スコア、エラー処理を検証します。Geminiへの実接続は不要です。
