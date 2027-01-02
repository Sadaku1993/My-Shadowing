import argparse
import subprocess
import sys
import time
from pathlib import Path

import httpx


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument(
        "--audio",
        default="test_audio/reference_audio.mp3",
    )
    parser.add_argument("--port", type=int, default=8765)
    parser.add_argument("--require-multiple", action="store_true")
    args = parser.parse_args()

    backend_directory = Path(__file__).resolve().parents[1]
    audio_path = (backend_directory / args.audio).resolve()
    if not audio_path.is_file():
        print(f"Audio file not found: {audio_path}", file=sys.stderr)
        return 2

    command = [
        sys.executable,
        "-m",
        "uvicorn",
        "app.main:app",
        "--host",
        "127.0.0.1",
        "--port",
        str(args.port),
    ]
    server = subprocess.Popen(
        command,
        cwd=backend_directory,
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
    )
    base_url = f"http://127.0.0.1:{args.port}"
    try:
        with httpx.Client(timeout=300) as client:
            for _ in range(60):
                try:
                    health = client.get(f"{base_url}/health")
                    if health.status_code == 200:
                        break
                except httpx.RequestError:
                    pass
                time.sleep(0.25)
            else:
                print("Backend server did not become ready.", file=sys.stderr)
                return 2

            mime_type = {
                ".wav": "audio/wav",
                ".mp3": "audio/mpeg",
                ".m4a": "audio/mp4",
            }.get(audio_path.suffix.lower(), "audio/mpeg")
            with audio_path.open("rb") as audio:
                response = client.post(
                    f"{base_url}/api/v1/reference/process",
                    files={
                        "audio_file": (
                            audio_path.name,
                            audio,
                            mime_type,
                        )
                    },
                )
            if response.status_code != 200:
                print(
                    f"Reference process failed: HTTP {response.status_code} "
                    f"{response.text}",
                    file=sys.stderr,
                )
                return 1

            result = response.json()
            process_id = result["process_id"]
            segments = result["segments"]
            if args.require_multiple and len(segments) <= 1:
                print(
                    "Expected multiple segments but received one.",
                    file=sys.stderr,
                )
                return 1

            for segment in segments:
                download = client.get(
                    f"{base_url}{segment['audio_download_url']}"
                )
                if download.status_code != 200 or not download.content:
                    print(
                        f"Segment download failed: HTTP {download.status_code}",
                        file=sys.stderr,
                    )
                    return 1

            deleted = client.delete(
                f"{base_url}/api/v1/reference/process/{process_id}"
            )
            if deleted.status_code != 200:
                print(
                    f"Process delete failed: HTTP {deleted.status_code}",
                    file=sys.stderr,
                )
                return 1

            print(
                "Integration check passed: "
                f"process_id={process_id}, segments={len(segments)}, "
                f"downloaded={len(segments)}, deleted=true"
            )
            return 0
    finally:
        server.terminate()
        server.wait(timeout=10)


if __name__ == "__main__":
    raise SystemExit(main())
