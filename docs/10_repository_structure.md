# リポジトリ構成

```text
My-Shadowing/
├── backend/
│   ├── app/
│   │   ├── api/
│   │   │   ├── pronunciation.py
│   │   │   ├── transcription.py
│   │   │   ├── audio_split.py
│   │   │   └── reference_process.py
│   │   ├── core/config.py
│   │   ├── prompts/
│   │   ├── schemas/
│   │   ├── services/
│   │   │   ├── audio.py
│   │   │   ├── gemini.py
│   │   │   ├── pronunciation_service.py
│   │   │   ├── transcription_service.py
│   │   │   ├── audio_splitter.py
│   │   │   └── reference_process_service.py
│   │   └── main.py
│   ├── tests/
│   ├── test_audio/
│   ├── requirements.txt
│   └── README.md
├── docs/
│   ├── 01_project_overview.md
│   ├── 02_requirements.md
│   ├── 03_system_architecture.md
│   ├── 04_screen_design.md
│   ├── 05_function_design.md
│   ├── 06_data_design.md
│   ├── 07_ai_integration.md
│   ├── 08_test_specification.md
│   ├── 09_development_roadmap.md
│   ├── 10_repository_structure.md
│   └── design/
│       ├── README.md
│       ├── screen_transition_spec.md
│       ├── ui_design_spec.md
│       ├── screens/
│       │   └── SC-007.md
│       └── assets/
├── lib/
│   └── main.dart
├── pubspec.yaml
└── README.md
```

## 方針

- `docs/design/`を画面仕様・画面ID・画面遷移・UIデザインの正本とする
- `backend/`をFastAPI・Gemini連携・音声処理の実装領域とする
- `lib/`をFlutter iOSアプリの実装領域とする
- `test_audio/`は手動API確認用。教材著作物は同梱しない
- 画面仕様と実装が変わった場合は、design正本・backend README・本文書を同期する
- 初期段階では存在しない機能用の空ディレクトリを大量に作らない

