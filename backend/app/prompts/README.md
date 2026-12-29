# 発音評価プロンプト設定

発音評価の添削観点・例・フィードバック優先順位・JSON出力指示は、
`pronunciation_evaluation.md`を正本として管理します。

## ファイル構成

```text
app/prompts/
  README.md
  __init__.py
  pronunciation_evaluation.md
```

- `pronunciation_evaluation.md`: Geminiへ渡す添削観点・出力指示の正本
- `__init__.py`: Markdown読み込み、お手本英文の差し込み、カテゴリ名抽出
- `README.md`: この設定ファイルの詳細な編集手順

`app/services/pronunciation_service.py`は、`__init__.py`の
`load_pronunciation_evaluation_prompt()`を呼び出してMarkdownを読み込み、
`{{reference_text}}`をリクエストのお手本英文へ置換してGeminiへ渡します。

## プロンプトファイルの構成

`pronunciation_evaluation.md`は、次の順序で構成されています。

1. 評価の優先順位
2. 添削カテゴリの定義と例
3. Good/Development Pointの出力ルール
4. お手本英文の差し込み位置（`{{reference_text}}`）
5. Geminiへ返してほしいJSON形式

カテゴリは、次の形式で記載します。

```markdown
- カテゴリ名: 定義
  - 例: 対象語句 -> 発話される音
```

カテゴリ名はMarkdownの`- カテゴリ名: 定義`行から読み込まれ、
`app/schemas/pronunciation.py`のカテゴリ検証にも利用されます。
Pythonコードにカテゴリ名を追加する必要はありません。

## 現在のカテゴリ

- `連結`: 語末の子音と次の語頭の母音がつながって発音される現象
- `消失`: 破裂音が他の子音の前に来た時、音が発話されずに消える現象
- `フラップのT`: 母音＋T＋母音の並びで、T音がダ行・ラ行のように発話される現象
- `弱系`: 前置詞・冠詞・代名詞など機能語が非常に弱く発音される現象
- `正解音声との差`: ネイティブ正解音声と提出音声が特に乖離している箇所

各カテゴリには、ネット上の発音資料を参考にした具体例を記載しています。
弱系は現在、精度を優先して`I like him`の1例のみを記載しています。
参考例の出典URLは`pronunciation_evaluation.md`内のHTMLコメントに記載し、
ロード時にコメントを除去してGeminiへ渡します。

## カテゴリを追加・変更する場合

1. `pronunciation_evaluation.md`のカテゴリ一覧へ、
   `- カテゴリ名: 定義`を追加または変更します。
2. カテゴリ数を変更した場合は、見出しの
   `添削・フィードバックは、次のNカテゴリを優先してください。`
   のNを新しいカテゴリ数へ更新します。
3. `categoryは「...」のいずれかだけを使用してください。`の一覧へ、
   新しいカテゴリ名を追加または変更します。
4. 追加カテゴリの具体例を、カテゴリ直下の`- 例:`として記載します。
   参考例を増やす場合は、ネット上の信頼できる発音資料を確認し、
   対象語句と発話される音の違いが明確な例を追加します。
   出典URLはMarkdownコメントとして記載します。
5. Good/Development Pointの出力ルールを、追加カテゴリに合わせて確認します。
6. JSON例の`category`が、新しいカテゴリ名を使用できることを確認します。
7. `python -m pytest tests/test_pronunciation_service.py`を実行します。
8. 必要に応じて、実音声を使ったAPI確認でGeminiが新カテゴリを出力することを確認します。

カテゴリ名はMarkdownから読み込まれるため、Pythonコードへカテゴリ名を
追加する必要はありません。ただし、Geminiへ返すカテゴリ一覧を明示する
`categoryは「...」のいずれかだけを使用してください。`は、
Markdown内で手動更新してください。

## 例を変更する場合

カテゴリ直下の`- 例:`を編集します。

例は、対象語句と発話される音の違いが明確になるように記載してください。

```markdown
- 例: 対象語句 -> 「ローマ字読み」ではなく「発話される音」
```

例を変更した場合は、実音声を使ったAPI確認で、
フィードバックへ例の考え方が反映されることを確認してください。

## 優先順位を変更する場合

`優先順位:`以下の項目を編集します。

- ネイティブ正解音声を基準にするか
- お手本テキストを補助資料として使うか
- 発音・リズム・イントネーションのどれを優先するか
- 4種類の音の変化をどの程度優先するか
- 正解音声との差を4種類の音の変化の後に比較するか

現在の優先順位は、次の順です。

1. 4種類の音の変化（連結・消失・フラップのT・弱系）
2. 正解音声との差

優先順位を変更した場合は、実音声を使ったAPI確認で、
Geminiが変更した優先順位に従うことを確認してください。

## Good/Development Pointの出力ルールを変更する場合

次の説明を編集します。

- `good_pointsは...`
- `development_pointsは...`
- `phraseは...`
- `categoryは...`
- `feedbackは...`
- `adviceは...`

Good Pointは適切に再現できた箇所、Development Pointは乖離または
再現できていない箇所を対象にします。Good Pointの`advice`は`null`、
Development Pointの`advice`は具体的な改善方法を返す設計です。
発話方法をアドバイスする場合は、英語の文字（ローマ字読み）ではなく
カタカナで発話される音を示します。

この設計を変更する場合は、`app/schemas/pronunciation.py`の
`validate_feedback_advice()`も同時に更新してください。

## JSON出力指示を変更する場合

`pronunciation_evaluation.md`の末尾にあるJSON例を編集します。

JSONの項目名・型・必須/任意を変更する場合は、
`app/schemas/pronunciation.py`のPydanticスキーマを同時に更新してください。

変更対象の例:

- `good_points` / `development_points`の項目追加
- `phrase` / `category` / `feedback` / `advice`の型変更
- `script`の追加・削除
- スコア項目の追加・削除

JSON例とPydanticスキーマが一致しない場合、Geminiの応答は
`InvalidEvaluationResponse`として拒否されます。

## お手本英文の差し込み位置

`{{reference_text}}`は、リクエストで指定されたお手本英文を
差し込むための置換文字列です。

この文字列を削除・変更すると、Geminiへ渡すお手本英文が
正しく差し込まれません。通常は、置換文字列として残してください。

## 反映の確認

設定変更後は、次を実行してください。

```bash
cd backend
python -m pytest tests/test_pronunciation_service.py
```

実音声を使ったAPI確認では、次を確認してください。

- 追加・変更したカテゴリがGood PointまたはDevelopment Pointの
  `category`として返る
- 例の考え方がフィードバックへ反映される
- JSON項目名・型がPydanticスキーマと一致する
- `{{reference_text}}`がリクエストのお手本英文へ置換される
