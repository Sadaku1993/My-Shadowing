import json
from datetime import datetime, timedelta, timezone
from pathlib import Path
from tempfile import gettempdir
from uuid import uuid4

_TTL = timedelta(hours=24)
_TEMP_ROOT = Path(gettempdir()) / "my-shadowing-reference-processes"


def create_process_directory(output_directory: str | None) -> tuple[str, Path, bool]:
    process_id = uuid4().hex
    if output_directory and output_directory.strip():
        directory = Path(output_directory).expanduser().resolve()
        directory.mkdir(parents=True, exist_ok=True)
        return process_id, directory, False
    directory = _TEMP_ROOT / process_id
    directory.mkdir(parents=True, exist_ok=True)
    return process_id, directory, True


def save_manifest(
    process_id: str,
    directory: Path,
    temporary: bool,
    source_filename: str,
    segments: list[dict],
) -> datetime:
    expires_at = datetime.now(timezone.utc) + _TTL
    manifest = {
        "process_id": process_id,
        "source_filename": source_filename,
        "directory": str(directory),
        "temporary": temporary,
        "expires_at": expires_at.isoformat(),
        "segments": segments,
    }
    manifest_path = _manifest_path(process_id, directory, temporary)
    manifest_path.write_text(json.dumps(manifest), encoding="utf-8")
    return expires_at


def load_manifest(process_id: str) -> dict | None:
    for manifest_path in _manifest_candidates(process_id):
        if not manifest_path.exists():
            continue
        try:
            manifest = json.loads(manifest_path.read_text(encoding="utf-8"))
        except (OSError, json.JSONDecodeError):
            continue
        if manifest.get("process_id") != process_id:
            continue
        return manifest
    return None


def delete_process(process_id: str) -> bool:
    manifest = load_manifest(process_id)
    if manifest is None:
        return False
    if not manifest.get("temporary"):
        return False
    directory = Path(manifest["directory"])
    if directory.exists():
        for child in directory.iterdir():
            if child.is_file():
                child.unlink()
            elif child.is_dir():
                for nested in child.rglob("*"):
                    if nested.is_file():
                        nested.unlink()
                child.rmdir()
        directory.rmdir()
    return True


def cleanup_expired() -> None:
    now = datetime.now(timezone.utc)
    if not _TEMP_ROOT.exists():
        return
    for directory in _TEMP_ROOT.iterdir():
        if not directory.is_dir():
            continue
        manifest = load_manifest(directory.name)
        if manifest is None:
            continue
        try:
            expires_at = datetime.fromisoformat(manifest["expires_at"])
        except (KeyError, ValueError):
            continue
        if expires_at <= now:
            delete_process(directory.name)


def _manifest_path(process_id: str, directory: Path, temporary: bool) -> Path:
    if temporary:
        return directory / "manifest.json"
    return Path(gettempdir()) / f".my-shadowing-process-{process_id}.json"


def _manifest_candidates(process_id: str):
    temporary = _TEMP_ROOT / process_id / "manifest.json"
    yield temporary
    if _TEMP_ROOT.exists():
        for directory in _TEMP_ROOT.iterdir():
            if directory.is_dir():
                yield directory / "manifest.json"
    for path in Path(gettempdir()).glob(
        f".my-shadowing-process-{process_id}.json"
    ):
        yield path
