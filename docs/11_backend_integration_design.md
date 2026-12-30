# Phase 4 backend統合設計

## 目的

Flutter iOSアプリからFastAPI backendへ接続し、SC-007で正解音声を処理して、
端末内の教材として保存できるようにする。

対象は次のAPIとする。

- `POST /api/v1/reference/process`: 正解音声統合処理
- `GET /api/v1/reference/process/{process_id}/segments/{segment_index}/audio`: 分割音声取得
- `GET /health`: 接続確認

発音評価APIはPhase 5の対象とし、この設計では接続順序と共通HTTP基盤のみ定義する。

## 現状のギャップ

現在の `POST /api/v1/reference/process`は次を返す。

- `saved_directory`: backendホスト上の保存先
- `source_filename`
- `segments[].audio_filename`
- `segments[].text_filename`
- `segments[].start`
- `segments[].end`
- `segments[].reason`
- `segments[].text`

Flutterから分割音声を取得できないため、次の問題がある。

- backendホスト上の `saved_directory`はiOS端末から参照できない。
- `audio_filename`だけでは、iOS側へ音声を取得する方法がない。
- `output_directory`をFlutterから指定すると、backendホスト上のパスを要求する。
- 処理完了後の一時ファイル寿命、削除、キャンセル、進捗が未定義。
- backend処理が完了しても、Flutter側の端末内保存が完了したとは限らない。

## 推奨アーキテクチャ

```text
Flutter iOS
  -> file_pickerで元音声を選択
  -> Dioでmultipart upload
  -> POST /api/v1/reference/process
  -> process_idとsegmentメタデータを受信
  -> GET .../segments/{index}/audioで分割音声を取得
  -> 元音声・分割音声・全文・分割本文を端末内へ保存
  -> metadata.jsonへ保存
  -> 教材一覧Providerへ反映

FastAPI Backend
  -> 音声検証
  -> 一時process_idフォルダへ分割・文字起こし
  -> process_idとダウンロードURLを返す
  -> 分割音声ダウンロード
  -> TTL後に一時フォルダを削除
```

Flutterからbackendへ通信するのはGemini処理時のみとする。保存済み教材・録音の再生はオフラインで利用できる。

MVPでは一般サーバー通信・クラウド同期を実装しない。
ただし、Gemini処理時のみFlutterからFastAPI backendへ通信する例外をMVPに含める。
Phase 4でFlutter統合を実装し、保存済み教材・録音は通信なしでもオフラインで利用できるようにする。

## API契約

### POST /api/v1/reference/process

`multipart/form-data`。

|フィールド|必須|説明|
|---|---|---|
|`audio_file`|はい|WAV / MP3 / M4A|
|`output_directory`|いいえ|既存curl互換用。Flutter統合では送信しない|
|`request_id`|いいえ|クライアント側の冪等ID。将来の再試行時に使用|

Flutter統合では `output_directory`を送信しない。backendはserver-side temporary directoryを作成する。

既存curl互換のため、`output_directory`指定時は従来のhost保存先へ保存する。
指定しない場合は `process_id`単位の一時フォルダへ保存する。

### 成功レスポンス

```json
{
  "process_id": "uuid",
  "source_filename": "reference_audio.mp3",
  "saved_directory": "/server/temporary/path",
  "expires_at": "2026-12-30T13:10:00+09:00",
  "segments": [
    {
      "segment_index": 1,
      "audio_filename": "reference_audio_001.mp3",
      "text_filename": "reference_audio_001.txt",
      "audio_download_url": "/api/v1/reference/process/uuid/segments/1/audio",
      "start": 0.0,
      "end": 30.0,
      "reason": "Sentence end",
      "text": "..."
    }
  ]
}
```

新規フィールド。

- `process_id`: 一時フォルダとダウンロードを識別するUUID
- `expires_at`: ダウンロードURLの有効期限
- `segment_index`: 1からの連番
- `audio_download_url`: 分割音声取得URL

互換フィールド。

- `saved_directory`: 既存curl互換用。Flutterでは参照しない
- `source_filename`
- `audio_filename`
- `text_filename`
- `start`
- `end`
- `reason`
- `text`

Flutterは `saved_directory`を端末保存先として使用しない。

### GET /api/v1/reference/process/{process_id}/segments/{segment_index}/audio

分割音声をバイナリで返す。

- `Content-Type`: 元音声のMIME
- `Content-Length`: 可能な場合に設定
- `Content-Disposition`: `attachment; filename="..."`を推奨
- `Cache-Control`: `no-store`
- `X-Process-Expires-At`: 有効期限

`process_id`と`segment_index`の組がmanifestに存在しない場合は404。
期限切れの場合は410。
一時フォルダ削除後は404または410。

### GET /health

接続確認に使用する。成功時 `{"status":"ok"}`。

## backend変更

現在のbackendを変更する場合、次を追加する。

1. `process_id`をUUIDで採番する。
2. `output_directory`未指定時はserver-side temporary directoryへ保存する。
3. 処理完了後にmanifestを作成する。
4. manifestに`process_id`、`source_filename`、`expires_at`、各segmentの
   `audio_filename`、`text_filename`、start/end/reason/textを保存する。
5. 分割音声取得endpointを追加する。
6. endpointはmanifestを参照し、パストラバーサルを防止する。
7. TTL後に一時フォルダを削除する。
8. `DELETE /api/v1/reference/process/{process_id}`を追加し、
   Flutterの保存完了後に一時フォルダを削除できるようにする。
9. `saved_directory`は既存curl互換用として残す。
10. Flutter統合では`output_directory`を送信しない。

バックエンドの一時フォルダは、処理完了後のダウンロードが完了するまで保持する。
推奨TTLは24時間。Flutterが保存完了後にDELETEを呼び、早期削除する。

## Flutter APIサービス

`ReferenceProcessApiService`を追加する。

```text
processReferenceAudio(audioFile, onSendProgress)
  -> ReferenceProcessResult

downloadSegmentAudio(audioDownloadUrl, onReceiveProgress)
  -> Uint8List

deleteProcess(processId)
  -> void

checkHealth()
  -> bool
```

HTTPクライアントは`dio`を推奨する。

- multipart upload progress
- download progress
- CancelToken
- timeout
- response validation
- 400/413/415/422/500/502/503のエラー分類

`http`パッケージでも実装可能だが、キャンセルとprogressを共通化しやすいDioを推奨する。

## iOS URL・ATS

### simulator

```text
http://127.0.0.1:8000
```

### iPhone実機

```text
http://<開発MacのLAN-IP>:8000
```

iPhoneから `127.0.0.1`はiPhone自身を参照するため使用しない。
開発MacとiPhoneを同一LANへ接続し、FastAPIを `0.0.0.0`で起動する。

### HTTPS

実運用または外部ネットワークではHTTPSを使用する。
開発時のHTTPは、iOS ATS例外として開発ホストのみ許可する。

`NSAppTransportSecurity`の例外ドメインは、開発用LAN IPまたは開発用ホスト名のみ許可する。
本番用の全ドメインHTTP許可はしない。

### URL設定

```text
--dart-define=BACKEND_BASE_URL=http://<LAN-IP>:8000
```

環境ごとにbase URLを切り替える。URLが空の場合は接続設定エラーとする。

## 状態遷移

SC-007の状態を次へ拡張する。

```text
idle
audio_selected
uploading
processing
response_received
downloading_segments
staging
saving
completed
error
cancelled
```

表示。

- uploading: upload progress
- processing: Gemini処理中。backendは進捗percentageを返さないためindeterminate
- response_received: 分割情報を受信
- downloading_segments: segment download progress
- staging: 端末一時領域へ書き込み
- saving: metadata・一覧反映
- completed: 教材一覧へ戻る
- error: 原因と次の操作
- cancelled: キャンセル完了。保存せず教材一覧へ戻る

## 進捗

### upload

Dioの`onSendProgress`で進捗を表示する。

### processing

現在のblocking APIではGemini処理のpercentageを取得できない。
「英文テキストを作成しています」とindeterminate表示する。

将来のasync job APIでは、`GET /jobs/{job_id}`から
`queued` / `splitting` / `transcribing` / `completed`を取得する。

### download

各segmentのdownload progressを表示する。

### save

端末ファイル・metadata・一覧反映のフェーズを表示する。

## キャンセル

Flutter側でDio CancelTokenを保持する。

- upload中: requestをキャンセル
- processing中: HTTP requestをキャンセル
- download中: downloadをキャンセル
- save中: 端末保存のキャンセル可能性を明示

blocking APIをキャンセルした場合、backend処理は続行する可能性がある。
そのため、backendはprocess_idを返せない場合でも一時フォルダをTTLで削除する。

trueなserver-side cancellationが必要な場合は、async job APIと
`DELETE /jobs/{job_id}`を実装する。

## エラー分類

|HTTP/status|Flutter表示|
|---|---|
|400|音声またはリクエスト内容を確認してください|
|413|ファイルサイズの上限を超えています|
|415|WAV / MP3 / M4Aの形式を確認してください|
|422|必須項目が不足しています。音声を再選択してください|
|500|backendの保存・分割処理に失敗しました|
|502|Geminiまたはbackend通信に失敗しました|
|503|Geminiまたはbackendが利用できません|
|network timeout|通信がタイムアウトしました。接続を確認してください|
|connection refused|backend URLまたはサーバー起動を確認してください|
|download 404|処理結果が見つかりません。再処理してください|
|download 410|処理結果の期限が切れました。再処理してください|
|save failure|端末への保存に失敗しました。空き容量と権限を確認してください|

エラー時は原因、次の操作、再試行可否を表示する。

## 端末保存フロー

1. 元音声を一時領域へコピーする。
2. `process_id`とsegmentメタデータを受信する。
3. 各segmentのaudio_download_urlをダウンロードする。
4. segment音声を一時領域へ保存する。
5. segment本文を一時領域のテキストとして保存する。
6. segment本文を結合し、全文テキストを組立てる。
7. 新教材IDを採番する。
8. 元音声を `source_audio.{拡張子}`へ保存する。
9. 分割音声を `segments/segment_001.{拡張子}`へ保存する。
10. 分割本文を `segments/segment_001.txt`へ保存する。
11. 全文テキストを `full_text.txt`へ保存する。
12. metadata.jsonを保存する。
13. 教材一覧へ反映する。
14. 保存成功条件を検証する。
15. backend temporary processをDELETEする。

`saved_directory`は参照しない。
元音声はFlutterが選択したファイルをローカルへコピーする。

## metadata.json

```json
{
  "id": "material-uuid",
  "title": "reference_audio",
  "sourceFilename": "reference_audio.mp3",
  "sourceAudioPath": ".../source_audio.mp3",
  "fullTextPath": ".../full_text.txt",
  "text": "...",
  "createdAt": "2026-12-30T12:10:00+09:00",
  "segments": [
    {
      "id": "segment-uuid",
      "materialId": "material-uuid",
      "audioPath": ".../segments/segment_001.mp3",
      "textPath": ".../segments/segment_001.txt",
      "startSec": 0,
      "endSec": 30,
      "reason": "Sentence end",
      "text": "..."
    }
  ]
}
```

metadata.jsonのpathは、端末内の絶対パスまたはDocuments相対パスのいずれかを統一する。
推奨はDocuments相対パスとし、アプリ再インストール後の絶対パス変更に耐える。

## 復旧

保存失敗時はSC-007仕様の復旧順に従う。

- 新教材フォルダを削除
- 保存前のmetadata一覧を復元
- 教材一覧Providerから新教材を除去
- 一時領域を削除
- backend processをDELETE
- 原因と次の操作を表示

backend DELETEに失敗した場合は、TTLによる自動削除を案内する。
メタデータ復元に失敗した場合は「保存は完了した可能性があります」と表示する。

## テスト

### unit

- multipart field・filename・MIME
- 400/413/415/422/500/502/503分類
- JSON schema validation
- `process_id`・segment_index・download URL検証
- expired 410
- download 404
- cancellation
- metadata mapping
- full text join
- old `filePath` JSON migration

### Widget

- uploading
- processing indeterminate
- downloading segments
- saving
- completed
- error
- cancelled
- 進捗・VoiceOver操作名

### 結合

- simulatorからbackendへ接続
- iPhone実機からLAN IPへ接続
- 60秒以下音声の1segment
- 長音声の複数segment
- segment download
- 元音声・segment音声・全文・segment本文の端末保存
- app restart後の教材一覧読み込み
- save failure rollback
- backend TTL cleanup
- Gemini unavailable

## 実装順序

1. backend: process_id・manifest・download endpoint・TTL cleanup
2. Flutter: dio・base URL config・API service
3. Flutter: response DTO・error mapping
4. Flutter: segment download・temp staging
5. Flutter: local material save・metadata・rollback
6. SC-007: upload/processing/downloading/saving/cancel/error UI
7. iPhone実機・simulator・LAN URL・ATS・Gemini unavailable確認

## 未決事項

- backend processの一時フォルダTTLを24時間とするか
- async job APIをPhase 4Aで導入するか
- metadata pathをDocuments相対パスに統一するか
- process_idの認証・アクセス制御を追加するか
- Gemini処理のserver-side cancellationを実装するか

推奨は、Phase 4Aではblocking API + process_id/download/TTLを導入し、
Phase 4Bでasync job API・進捗・server-side cancellationを導入する。
