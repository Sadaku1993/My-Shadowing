# 開発ロードマップ

## Phase 1: 基盤

- Flutterプロジェクト作成
- Riverpod・テーマ・ルーティング
- 教材モデル・保存領域
- 教材一覧・SC-007画面

## Phase 2: 再生・字幕・録音

- 音声再生・速度・シーク・A-Bリピート
- 字幕解析・表示
- 録音・録音一覧・削除
- 教材音声と録音の比較再生

## Phase 3: backend・Gemini

- FastAPI基本構成
- 発音評価API
- 文字起こしAPI
- 音声分割API
- 正解音声統合処理API
- Geminiプロンプト・エラー処理

## Phase 4: SC-007統合

- `docs/11_backend_integration_design.md`のAPI契約・保存・エラー・キャンセル・復旧を確定
- backend process_id・manifest・分割音声download endpoint・TTL cleanupを実装
- Flutterから正解音声統合処理APIを呼び出す
- 分割音声・文字起こし本文を教材モデルへ保存
- 作成結果確認・再作成・保存・キャンセル
- 保存完了後教材一覧へ戻る

## Phase 5: 発音評価・履歴

- 発音評価APIをFlutterへ接続
- Good / Development Point表示
- 添削結果一覧・詳細・スクリプト
- 練習履歴・教材別集計

## Phase 6: 品質・リリース

- iPhone実機テスト
- VoiceOver・Dynamic Type
- 権限・通信・保存失敗
- ffmpeg / ffprobe・Gemini利用不可
- リリース準備

