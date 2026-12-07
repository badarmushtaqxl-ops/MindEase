"""DEV ONLY: switch the app to the dev login and print a token for the dev
student (for curl / scripts). The app itself no longer gets a fixed token: it
starts on the real start flow and logs in through /api/v1/dev-auth (sign up,
sign in, or "Continue as test student"). The backend checks every token
exactly like a real Supabase token (no bypass).

Works only against the LOCAL dev database (scripts/dev_db.ps1) with a local
HS256 secret in backend/.env. Refuses anything else, so it can never forge a
token for the real Supabase project.

    backend\\.venv\\Scripts\\python scripts\\dev_token.py
        sets AUTH_PROVIDER=dev in app/env/dev.json and prints a dev-student token
"""

import json
import sys
import time
from pathlib import Path
from urllib.parse import urlparse

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "backend"))

import jwt  # noqa: E402

from app.core.config import get_settings  # noqa: E402

DEV_STUDENT = "d0000000-0000-4000-8000-000000000001"
DAYS = 30


def main() -> int:
    s = get_settings()
    host = urlparse(s.database_url.replace("+asyncpg", "")).hostname
    if s.app_env == "prod" or host not in ("localhost", "127.0.0.1"):
        print("Refused: dev tokens only for APP_ENV=dev with a localhost DATABASE_URL.")
        return 1
    if not s.supabase_jwt_secret:
        print("Refused: SUPABASE_JWT_SECRET is empty in backend/.env (run scripts/dev_db.ps1).")
        return 1

    now = int(time.time())
    token = jwt.encode(
        {"sub": DEV_STUDENT, "aud": "authenticated", "role": "authenticated",
         "iat": now, "exp": now + DAYS * 86400},
        s.supabase_jwt_secret,
        algorithm="HS256",
    )  # fmt: skip

    dev_json = ROOT / "app" / "env" / "dev.json"
    example = ROOT / "app" / "env" / "dev.example.json"
    data = json.loads((dev_json if dev_json.exists() else example).read_text(encoding="utf-8"))
    data["DEV_FAKE_LOGIN"] = True
    data["DEV_STUDENT_TOKEN"] = token
    dev_json.write_text(json.dumps(data, indent=2) + "\n", encoding="utf-8")
    print(f"Wrote dev login to app/env/dev.json (valid {DAYS} days, dev student {DEV_STUDENT}).")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
