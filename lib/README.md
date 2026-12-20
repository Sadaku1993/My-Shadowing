# Flutter app structure

Organize implementation by user-facing feature. Keep app-wide routing, theme, and shared utilities outside feature folders. Add `data/`, `domain/`, and `presentation/` subfolders inside a feature only when the implementation needs them; avoid empty placeholder trees.

```text
lib/
├── app/
│   ├── app.dart
│   └── router.dart
├── core/
│   ├── theme/
│   ├── errors/
│   └── utils/
├── features/
│   ├── library/
│   │   ├── data/
│   │   ├── domain/
│   │   └── presentation/
│   ├── practice/
│   │   ├── data/
│   │   ├── domain/
│   │   └── presentation/
│   └── history/
│       ├── data/
│       ├── domain/
│       └── presentation/
├── shared/
│   └── widgets/
└── main.dart
```

Keep screen-specific widgets and state close to their feature. Put widgets in `shared/` only when multiple features use them. Add or update tests alongside the feature they cover.
