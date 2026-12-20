# システムアーキテクチャ

## 全体構成

Flutter → Screens / Widgets → Services / Repositories → Local Storage

## レイヤー

- models: 教材、字幕、録音、練習履歴のデータ構造
- services: 音声再生、録音、字幕解析、権限管理
- repositories: 保存データへのアクセス
- screens: 画面単位の状態管理・操作
- widgets: 再利用可能なUI部品

## データ保存

- Material（動画・音声・字幕）は端末ストレージ
- メタデータはHiveまたはIsar
- 設定値はShared Preferences

## 外部依存

- just_audio
- record
- file_picker
- permission_handler
- path_provider
- shared_preferences
- flutter_riverpod

外部サーバーへの依存は設けず、初期版はオフライン利用を前提とする。
