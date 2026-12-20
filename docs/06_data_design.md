# データ設計

## Material

- id: String
- title: String
- filePath: String
- subtitlePath: String?
- durationMs: int
- createdAt: DateTime
- lastPracticedAt: DateTime?

## Recording

- id: String
- materialId: String
- filePath: String
- durationMs: int
- createdAt: DateTime

## PracticeRecord

- id: String
- materialId: String
- practicedAt: DateTime
- durationMs: int
- repeatCount: int

## UserSettings

- defaultSpeed: double
- subtitleVisible: bool
- repeatCount: int
