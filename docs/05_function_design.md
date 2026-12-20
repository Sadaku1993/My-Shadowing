# 機能設計

## AudioPlayerService

- load(path)
- play()
- pause()
- seek(duration)
- setSpeed(double)
- setLoopRange(start, end)
- dispose()

## RecordingService

- startRecording(path)
- stopRecording()
- cancelRecording()

## SubtitleService

- parseSrt(path)
- parseVtt(path)
- getSubtitleAt(duration)

## PracticeRepository

- getAllMaterials()
- addMaterial(Material)
- deleteMaterial(id)
- savePracticeRecord(record)
- getPracticeRecords(materialId)

## 状態遷移

1. idle
2. loading
3. ready
4. playing
5. paused
6. recording
7. error
