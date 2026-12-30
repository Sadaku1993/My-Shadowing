# 機能設計

## Flutterサービス

### AudioPlayerService

- load(path)
- play()
- pause()
- seek(duration)
- setSpeed(double)
- setLoopRange(start, end)
- dispose()

### RecordingService

- startRecording(path)
- stopRecording()
- cancelRecording()
- dispose()

### ReferenceProcessApiService

- processReferenceAudio(audioFile, outputDirectory)
- `POST /api/v1/reference/process`
- 保存ファイル名・区間・文字起こし本文を受け取る

### PronunciationApiService

- evaluate(referenceText, referenceAudio, submittedAudio)
- `POST /api/v1/pronunciation/evaluate`

## backendサービス

### AudioSplitService

- ffprobeで音声長を取得
- 60秒以下なら1区間
- 60秒超ならGeminiへ音声分析を依頼
- 自然な区切りJSONを検証
- ffmpegで分割保存

### TranscriptionService

- 単一音声をGeminiへ送信
- 英文テキストだけを返す
- 空レスポンスを拒否

### ReferenceProcessService

- 元音声名のベース名を取得
- AudioSplitServiceで分割
- 分割音声ごとにTranscriptionServiceを呼び出す
- 元音声名＋連番で音声・テキスト保存
- 区間情報・文字起こし本文を返す

### PronunciationService

- 発音評価API専用
- 文字起こし・分割・統合処理とは分離

## 状態遷移

1. idle
2. loading
3. audio_selected
4. processing
5. transcription_ready
6. saving
7. completed
8. error

