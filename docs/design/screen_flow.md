# 画面遷移図

> 状態: 初期案。ユーザー提供の画面遷移図・UIデザインを受領後に確定します。

## 画面ID一覧

|画面ID|画面名|仕様書|
|---|---|---|
|SC-001|教材一覧|[library.md](screens/library.md)|
|SC-002|教材追加|OSのファイル選択UIを利用。独自画面を実装する場合はこのIDを使用|
|SC-003|練習|[practice.md](screens/practice.md)|
|SC-004|練習履歴|[history.md](screens/history.md)|
|SC-005|字幕設定|[subtitle_settings.md](screens/subtitle_settings.md)|

アプリ起動は画面ではなく起動イベントとして扱います。録音中は独立画面ではなく、SC-003（練習画面）の状態です。

```mermaid
flowchart TD
    Launch((アプリ起動)) --> Library[SC-001 教材一覧]
    Library -->|教材を選択| Practice[SC-003 練習]
    Library -->|追加| Import[SC-002 教材追加]
    Import -->|追加成功| Library
    Import -->|キャンセル / エラー| Library
    Library -->|履歴| History[SC-004 練習履歴]
    History -->|教材を選択| Practice
    Practice -->|字幕を追加・編集| Subtitle[SC-005 字幕設定]
    Subtitle -->|保存 / キャンセル| Practice
    Practice -->|録音開始| Recording{{SC-003 練習：録音中状態}}
    Recording -->|停止・保存 / キャンセル| Practice
    Practice -->|戻る| Library
```

## 遷移ルール

|現在画面|操作|遷移先|条件・結果|
|---|---|---|---|
|起動イベント|起動完了|SC-001 教材一覧|ローカルデータを読み込む|
|SC-001 教材一覧|教材を選択|SC-003 練習|教材が利用可能|
|SC-001 教材一覧|追加|SC-002 教材追加|OSのファイル選択UIを開始|
|SC-002 教材追加|選択完了|SC-001 教材一覧|対応形式なら登録|
|SC-002 教材追加|キャンセル / エラー|SC-001 教材一覧|エラー内容を通知|
|SC-001 教材一覧|履歴|SC-004 練習履歴|履歴一覧を表示|
|SC-004 練習履歴|教材を選択|SC-003 練習|対象教材を開く|
|SC-003 練習|字幕設定|SC-005 字幕設定|字幕ファイル選択・編集|
|SC-005 字幕設定|保存 / キャンセル|SC-003 練習|保存時は字幕を反映|
|SC-003 練習|録音開始|SC-003 練習：録音中状態|マイク権限が許可済み|
|SC-003 練習：録音中状態|停止・保存 / キャンセル|SC-003 練習|保存または録音を破棄|
|SC-003 練習|戻る|SC-001 教材一覧|再生を停止して戻る|

## 画面状態

- 読み込み中、空状態、エラー状態を該当画面仕様に記載する。
- 権限拒否時は理由と設定画面への案内を表示する。
- 画面IDの正本は [`screens/README.md`](screens/README.md) とし、新規画面追加時は一覧・図・画面仕様を同時に更新する。
