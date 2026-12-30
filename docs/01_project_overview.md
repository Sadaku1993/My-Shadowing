# プロジェクト概要

## 名称

My-Shadowing

## 目的

iPhoneで英語シャドーイングを継続しやすくする個人利用向けアプリを開発する。教材の追加、音声再生、字幕、録音、発音添削、練習履歴を端末内で管理し、必要なAI処理はbackend API経由でGeminiへ依頼する。Flutterからbackendへ接続する統合は現在の開発対象として進行中。

## 対象ユーザー

- 英語学習者本人
- 正解音声教材を自分で準備できるユーザー

## 対応環境

- iOSのみ
- Flutter / Dartによるアプリ
- FastAPI backendによるGemini連携・音声処理
- 開発はWindows / iPadからGitHub Codespaces等で実施

## 正本

- 画面ID・画面名・画面遷移: `design/README.md`、`design/screen_transition_spec.md`
- UIデザイン: `design/ui_design_spec.md`
- 画面仕様: `design/screens/`
- SC-007学習教材追加: `design/screens/SC-007.md`

## MVPの範囲

1. 教材一覧と教材追加
2. 正解音声だけをアップロードし、Gemini APIで英文テキストを作成
3. 長い正解音声を自然な区切りで分割
4. 分割音声ごとの文字起こし保存
5. 音声再生・速度変更・A-Bリピート
6. 字幕表示・非表示
7. 録音・正解音声との比較再生
8. Geminiによる発音評価
9. 練習履歴・添削結果一覧

## 現在の実装状態

- Flutter側は最小初期ファイルが中心
- backendはFastAPIで、発音評価、文字起こし、音声分割、正解音声統合処理APIを実装
- 正解音声統合処理APIは最終利用APIとして `POST /api/v1/reference/process`
- Flutterからbackendへ接続する統合は未完了。backend APIは開発・検証用として利用可能
- 音声・録音・教材データは端末内保存を原則とする
- 教材・録音はオフラインで利用可能
- Gemini処理時のみ、FlutterからFastAPI backendへ通信し、backend経由でGeminiへ音声を送信する
- 一般サーバー通信・クラウド同期はMVP対象外。Gemini処理時のみのbackend通信をMVPに含める
- Gemini利用時は音声を外部APIへ送信するため、利用者への明示が必要

