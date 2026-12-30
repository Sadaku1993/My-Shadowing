# システムアーキテクチャ

## 全体構成

```text
Flutter iOS App
  -> Riverpod / Screens / Widgets
  -> Services / Repositories
  -> Local Storage

FastAPI Backend
  -> API routers
  -> Services
  -> GeminiService
  -> Gemini API

Flutter -> FastAPI (対象統合: SC-007 / 発音評価 / 正解音声処理)
```

## Flutter側

- `lib/main.dart`: アプリ起動
- `features/`: 教材、練習、履歴を機能単位で分割
- `services/`: 再生、録音、権限、AI API呼び出し
- `repositories/`: ローカル保存へのアクセス
- Riverpodによる状態管理
- 音声・録音・教材データは端末内保存
- 教材・録音はオフラインで利用可能
- Gemini処理時のみ、FlutterからFastAPI backendへ通信する
- 現在は最小初期ファイル。backend APIへのFlutter接続統合は未完了

## FastAPI backend

- `app/main.py`: router登録・health
- `app/api/`: pronunciation / transcription / audio_split / reference_process
- `app/services/`: audio検証、Gemini、発音評価、文字起こし、分割、統合処理
- `app/schemas/`: APIレスポンス
- `app/prompts/`: Geminiプロンプト
- `tests/`: API・service・Geminiモック・音声検証

## API

- `POST /api/v1/pronunciation/evaluate`: 発音評価
- `POST /api/v1/transcription/create`: 単一音声の文字起こし
- `POST /api/v1/audio/split`: 音声分割
- `POST /api/v1/reference/process`: 正解音声統合処理（最終利用API）
- `GET /health`

## 統合処理フロー

1. 正解音声をアップロード
2. 音声検証・長さ取得
3. 60秒以下なら1区間
4. 60秒超ならGeminiへ音声と分割プロンプトを送信
5. Geminiが自然な区切りJSONを返す
6. ffprobeで長さ確認、ffmpegで分割保存
7. 分割音声ごとに文字起こしAPIのserviceを呼び出す
8. 元音声名＋連番で音声・テキストを保存
9. JSONレスポンスでファイル名・区間・文字起こし本文を返す

## オフラインと通信

- 教材・録音の再生、字幕表示、録音一覧、端末内保存はオフラインで利用できる。
- Gemini処理が必要な場合のみ、FlutterからFastAPI backendへ通信する。
- backendがGeminiへ音声を送信し、文字起こし・分割・発音評価の結果を返す。
- 通信がない場合でも、保存済み教材・録音のオフライン利用を妨げない。
- MVPでは一般サーバー通信・クラウド同期を実装しない。
- ただし、Gemini処理時のみFlutterからFastAPI backendへ通信する例外をMVPに含める。
- 保存済み教材・録音は通信なしでもオフラインで利用できる。
- Phase 4でFlutter統合を実装し、Gemini処理時のみFlutterからbackendへ通信する。

## 外部依存

- Flutter: just_audio、record、file_picker、permission_handler、path_provider、shared_preferences、flutter_riverpod
- backend: FastAPI、google-genai、httpx、python-multipart、pytest
- 音声分割: ffmpeg / ffprobe
- AI: Gemini API

