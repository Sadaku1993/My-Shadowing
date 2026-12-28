import sys

from app.core.config import ConfigurationError
from app.services.gemini import GeminiService, GeminiServiceError


def main() -> int:
    try:
        result = GeminiService().generate_text("Reply with OK only.")
    except ConfigurationError as exc:
        print(f"Configuration error: {exc}", file=sys.stderr)
        return 2
    except GeminiServiceError:
        print("Gemini connection check failed.", file=sys.stderr)
        return 1

    print(result)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
