# AI連携方針

## Gemini利用範囲

- 発音評価: 正解音声、提出音声、お手本テキストをGeminiへ送信
- 文字起こし: 単一音声をGeminiへ送信
- 音声分割: 長い音声をGeminiへ送信し自然な区切りJSONを取得
- 正解音声統合処理: 分割と文字起こしを統合

## 最終利用API

`POST /api/v1/reference/process` を正解音声処理の最終利用APIとして使用する。音声分割APIと文字起こしAPIは個別検証・保守用として残す。

## 統合処理

1. 正解音声をアップロード
2. ffprobeで長さ取得
3. 60秒以下なら1区間
4. 60秒超ならGeminiで自然な区切りを取得
5. ffmpegで分割保存
6. 分割音声ごとにGemini文字起こし
7. 元音声名＋連番で音声・テキスト保存

## 発音評価

`POST /api/v1/pronunciation/evaluate` は音声分割・文字起こし・統合処理とは分離する。発音評価専用のprompt・service・schemaを使用する。

## プライバシー

- 教材・録音はオフラインで利用可能
- Gemini処理時のみ、FlutterからFastAPI backendへ通信する
- 一般サーバー通信・クラウド同期はMVP対象外。Gemini処理時のみのbackend通信をMVPに含める
- Gemini利用時はbackend経由で音声を外部APIへ送信する
- 利用者へ送信内容と目的を明示する
- 音声・録音・教材は端末内保存を原則とする
- backendはリクエスト処理後に音声をアプリケーションで保持しない
- APIキーは `.env` に保存し、Gitへコミットしない

