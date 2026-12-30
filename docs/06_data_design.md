# データ設計

## Flutterモデル

### Material

- id: String
- title: String
- sourceAudioPath: String
- fullTextPath: String?
- subtitlePath: String?
- text: String?
- segments: List<ReferenceSegment>
- durationMs: int
- createdAt: DateTime
- lastPracticedAt: DateTime?
- filePath: String（deprecated互換getter。sourceAudioPathを返す）

### ReferenceSegment

- id: String
- materialId: String
- audioPath: String
- textPath: String
- startSec: double
- endSec: double
- reason: String
- text: String
- audioFilePath: String（deprecated互換getter。audioPathを返す）
- textFilePath: String（deprecated互換getter。textPathを返す）

### Recording

- id: String
- materialId: String
- filePath: String
- durationMs: int
- createdAt: DateTime

### PracticeRecord

- id: String
- materialId: String
- practicedAt: DateTime
- durationMs: int
- repeatCount: int

### PronunciationResult

- overallScore: int?
- pronunciationScore: int?
- fluencyScore: int?
- intonationScore: int?
- feedback: String
- script: String
- goodPoints: list
- developmentPoints: list

## backendレスポンス

### ReferenceProcessResponse

- saved_directory
- source_filename
- segments[]
  - audio_filename
  - text_filename
  - start
  - end
  - reason
  - text

### TranscriptionResponse

- text
- saved_path

### AudioSplitResponse

- saved_directory
- segments[]
  - filename
  - start
  - end
  - reason

## 保存先

- 音声・録音・教材・文字起こしテキストは端末内保存を原則とする
- 教材・録音はオフラインで利用可能
- Gemini処理時のみ、FlutterからFastAPI backendへ通信し、backend経由でGeminiへ音声を送信する
- 一般サーバー通信・クラウド同期はMVP対象外。Gemini処理時のみのbackend通信をMVPに含める
- SC-007のFlutter保存先はiOSアプリのDocuments配下の
  `My-Shadowing/materials/{materialId}/`
- 元音声は `source_audio.{拡張子}` とする
- 全文テキストは `full_text.txt` とする
- 分割音声は `segments/segment_001.{拡張子}`、
  `segments/segment_002.{拡張子}` ... とする
- 分割文字起こしは `segments/segment_001.txt`、
  `segments/segment_002.txt` ... とする
- 教材メタデータは `metadata.json` に保存する
- metadata.jsonの `sourceAudioPath` は
  `My-Shadowing/materials/{materialId}/source_audio.{拡張子}` を指す
- metadata.jsonの `fullTextPath` は
  `My-Shadowing/materials/{materialId}/full_text.txt` を指す
- ReferenceSegmentの `audioPath` は
  `.../segments/segment_001.{拡張子}` を指す
- ReferenceSegmentの `textPath` は
  `.../segments/segment_001.txt` を指す
- LearningMaterial.textは全文英文テキストの本文、
  ReferenceSegment.textは分割本文を表す
- backend統合APIの `saved_directory` はbackendホスト上の保存先であり、
  Flutterの端末内保存先として使用しない
- backend統合APIから返された音声・文字起こし内容をFlutter側で端末内へコピーする
- 同名音声は上書きせず、新規教材IDのフォルダへ保存する
- 教材タイトルは元音声名から拡張子を除いた文字列を初期値とし、
  自動生成タイトルが重複した場合は `(2)`、`(3)` ... を付与する
- 保存完了はファイル・メタデータ・教材一覧反映の検証後にのみ確定する
- 保存失敗時は新教材のファイル、メタデータ、一覧状態を以前の状態へ戻す
