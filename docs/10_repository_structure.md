# 推奨フォルダ構成

```text
my-shadowing-app/
├── .github/
│   └── copilot-instructions.md
├── docs/
│   ├── 01_project_overview.md
│   ├── 02_requirements.md
│   ├── 03_system_architecture.md
│   ├── 04_screen_design.md          # design/への案内
│   ├── 05_function_design.md
│   ├── 06_data_design.md
│   ├── 07_ai_integration.md
│   ├── 08_test_specification.md
│   ├── 09_development_roadmap.md
│   └── design/
│       ├── README.md
│       ├── screen_transition_spec.md
│       ├── ui_design_spec.md
│       ├── screens/
│       │   ├── SC-001.md
│       │   ├── SC-002.md
│       │   ├── SC-003.md
│       │   ├── SC-004.md
│       │   ├── SC-005.md
│       │   ├── SC-006.md
│       │   └── SC-007.md
│       └── assets/
│           └── README.md
├── assets/
│   └── images/                      # アプリで使用する画像のみ
├── lib/
│   ├── app/                          # アプリ設定・ルーティング
│   ├── core/                         # 共通ユーティリティ・テーマ・エラー
│   ├── features/
│   │   ├── library/                  # 教材一覧・追加
│   │   ├── practice/                 # 再生・録音・字幕
│   │   └── history/                  # 練習履歴
│   ├── shared/                       # 複数機能で共有するUI
│   └── main.dart
├── test/
│   ├── features/
│   └── shared/
├── ios/
├── pubspec.yaml
└── README.md
```

## 方針

- 設計資料は `docs/`、アプリ実行時に使う画像等は `assets/` に分離します。
- `docs/design/README.md`を画面仕様・画面IDの正本、`docs/design/screen_transition_spec.md`を画面遷移の正本、`docs/design/`をUI仕様の正本とし、画面単位で仕様を分割します。
- Flutterコードはレイヤー別の空フォルダではなく、機能単位の`features/`を基本にします。機能内で必要に応じて`data/`, `domain/`, `presentation/`に分けます。
- 初期段階では存在しない機能用の空ディレクトリを大量に作らず、実装開始時に追加します。
- `ios/`などFlutter CLIが生成するプラットフォームファイルは、Flutterプロジェクト作成後に管理します。
- このリポジトリには設計資料とFlutterの最小初期ファイルがある段階です。画面デザインは受領後に確定します。
