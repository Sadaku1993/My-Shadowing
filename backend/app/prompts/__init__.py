import re
from pathlib import Path
from functools import lru_cache


_PRONUNCIATION_EVALUATION_PROMPT_PATH = (
    Path(__file__).with_name("pronunciation_evaluation.md")
)
_TRANSCRIPTION_PROMPT_PATH = Path(__file__).with_name("audio_transcription.md")
_AUDIO_SPLIT_PROMPT_PATH = Path(__file__).with_name("audio_split.md")


def load_pronunciation_evaluation_prompt(reference_text: str) -> str:
    prompt_template = _PRONUNCIATION_EVALUATION_PROMPT_PATH.read_text(
        encoding="utf-8"
    )
    prompt_without_comments = re.sub(
        r"<!--.*?-->",
        "",
        prompt_template,
        flags=re.DOTALL,
    )
    return prompt_without_comments.replace("{{reference_text}}", reference_text)


def load_audio_transcription_prompt() -> str:
    return _TRANSCRIPTION_PROMPT_PATH.read_text(encoding="utf-8")


def load_audio_split_prompt(duration: float) -> str:
    prompt = _AUDIO_SPLIT_PROMPT_PATH.read_text(encoding="utf-8")
    return (
        f"{prompt}\n\n"
        f"音声の正確な長さは{duration:.4f}秒です。\n"
        "必ず30秒以上60秒以下の区間を作り、最後の区間だけ30秒未満でも構いません。\n"
        "短い導入部分だけを区間にしないでください。"
    )


@lru_cache(maxsize=1)
def get_sound_change_categories() -> tuple[str, ...]:
    prompt_template = _PRONUNCIATION_EVALUATION_PROMPT_PATH.read_text(
        encoding="utf-8"
    )
    categories: list[str] = []
    in_category_section = False
    for line in prompt_template.splitlines():
        if (
            line.startswith("添削・フィードバックは、次の")
            and line.endswith("カテゴリを優先してください。")
        ):
            in_category_section = True
            continue
        if in_category_section and line.startswith("good_pointsは"):
            break
        if in_category_section and line.startswith("- ") and ": " in line:
            categories.append(line[2:].split(": ", 1)[0])
    return tuple(categories)
