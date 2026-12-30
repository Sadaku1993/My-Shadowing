# My-Shadowing

iOS向けの英語シャドーイング練習アプリです。正解音声だけをアップロードし、
Gemini APIで英文テキストを作成して教材を追加することを目標にしています。

## 現在の状態

- Flutter / Dartの最小初期プロジェクト
- Riverpod、再生、録音、ファイル選択、権限管理の依存を定義済み
- Flutterからbackendへ接続する統合は未完了
- FastAPI backendは発音評価・文字起こし・音声分割・正解音声統合処理を実装済み
- 画面仕様・画面遷移・UIデザインの正本は `docs/design/`

## 主な機能

- 教材一覧・SC-007学習教材追加
- 正解音声だけをアップロード
- Gemini APIで英文テキストを作成
- 長い正解音声を自然な区切りで30〜60秒程度へ分割
- 分割音声ごとに文字起こし
- 元音声名＋連番で分割音声・文字起こしテキストを保存
- 音声再生・速度変更・A-Bリピート
- 字幕表示・非表示
- 録音・正解音声との比較再生
- Geminiによる発音評価
- 練習履歴・添削結果一覧

## backend API

FastAPI backendは `backend/` にあります。

|API|役割|
|---|---|
|`POST /api/v1/reference/process`|正解音声の統合処理。最終利用API|
|`POST /api/v1/audio/split`|音声の自動分割|
|`POST /api/v1/transcription/create`|単一音声の文字起こし|
|`POST /api/v1/pronunciation/evaluate`|発音評価|
|`GET /health`|ヘルスチェック|

正解音声統合処理APIは、音声を読み込み、長い場合はGeminiで自然な区切りを判定して分割し、
分割音声ごとにGeminiで文字起こし、音声・テキストを保存します。
Flutterから利用する最終APIは `POST /api/v1/reference/process`です。

backendのセットアップ、サーバー起動、Linux/macOS・Windows PowerShellの呼び出し例は
[backend/README.md](backend/README.md)を参照してください。

## 設計資料

- [docs/README.md](docs/README.md): ドキュメント一覧
- [プロジェクト概要](docs/01_project_overview.md)
- [要件定義](docs/02_requirements.md)
- [システム構成](docs/03_system_architecture.md)
- [画面設計](docs/04_screen_design.md)
- [機能設計](docs/05_function_design.md)
- [データ設計](docs/06_data_design.md)
- [AI連携](docs/07_ai_integration.md)
- [テスト仕様](docs/08_test_specification.md)
- [開発ロードマップ](docs/09_development_roadmap.md)
- [リポジトリ構成](docs/10_repository_structure.md)
- [Phase 4 backend統合設計](docs/11_backend_integration_design.md)
- [画面仕様・遷移・デザイン資料](docs/design/README.md)

## 開発環境

- iOSのみ
- Flutter / Dart
- Riverpod
- FastAPI / Python 3.11以上
- Gemini API
- ffmpeg / ffprobe
- Windows / iPad / GitHub Codespaces / VS Code

## 保存・プライバシー

- 音声・録音・教材データは端末内保存を原則とする
- 教材・録音はオフラインで利用可能
- Gemini処理時のみ、FlutterからFastAPI backendへ通信し、backend経由でGeminiへ音声を送信する
- 一般サーバー通信・クラウド同期はMVP対象外。Gemini処理時のみのbackend通信をMVPに含める
- Gemini利用時は音声を外部APIへ送信するため、利用者へ送信内容・目的を明示する
- 教材著作物はリポジトリへ同梱しない
- APIキーは `.env` に保存し、Gitへコミットしない
