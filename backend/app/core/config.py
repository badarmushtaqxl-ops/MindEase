"""All backend settings, read from .env (repo root or backend/). No secrets in code.

MINDEASE_ENV_FILE=<file> reads ONLY that file instead (relative paths start in
backend/), e.g. `.env.supabase` for the real Supabase project, so the local
dev `.env` stays as it is.
"""

import os
from functools import lru_cache
from pathlib import Path

from pydantic import model_validator
from pydantic_settings import BaseSettings, SettingsConfigDict

BACKEND_DIR = Path(__file__).resolve().parents[2]
ROOT_DIR = BACKEND_DIR.parent


def _env_files() -> tuple[Path, ...]:
    chosen = os.environ.get("MINDEASE_ENV_FILE", "").strip()
    if not chosen:
        return (ROOT_DIR / ".env", BACKEND_DIR / ".env")
    path = Path(chosen)
    path = path if path.is_absolute() else BACKEND_DIR / path
    if not path.is_file():
        raise FileNotFoundError(f"MINDEASE_ENV_FILE not found: {path}")
    return (path,)


# The smallest group the admin may see outside dev (DECISIONS 2026-12-10).
PRIVACY_FLOOR = 3


class Settings(BaseSettings):
    model_config = SettingsConfigDict(
        env_file=_env_files(),
        env_file_encoding="utf-8",
        extra="ignore",
    )

    app_env: str = "dev"  # dev | test | prod

    # Supabase
    supabase_url: str = ""  # https://<project-ref>.supabase.co
    # Only for legacy projects that sign tokens with HS256. Leave empty when the
    # project uses JWT signing keys (ES256/RS256) — then the JWKS endpoint is used.
    supabase_jwt_secret: str = ""
    # The PUBLIC publishable key (the same one the app has; not a secret). Used
    # only for the admin's "Reset password" button (Supabase /recover).
    supabase_publishable_key: str = ""
    # Where the reset link of the admin's "Reset password" opens: students and
    # counselors → the phone app (or http://localhost:3000/ for the student app
    # in Chrome), admins → the admin web. Both must be in Supabase → URL
    # Configuration → Redirect URLs.
    reset_redirect_app: str = "pk.edu.cuiwah.mindease://reset-password"
    reset_redirect_admin: str = "http://localhost:5555/"

    # Database: the backend logs in as mindease_api, never as postgres/service_role.
    # postgresql+asyncpg://mindease_api:<password>@<host>:5432/postgres
    database_url: str = ""

    # Admin counts: groups smaller than this are hidden (rule 14, real value 5).
    # Below 5 only with APP_ENV=dev (made-up demo data; DECISIONS 2026-12-07).
    admin_min_group_size: int = 3

    # Comma-separated web origins allowed to call the API. 5555 = the admin portal
    # in Chrome (flutter run -t lib/main_admin.dart -d chrome --web-port 5555).
    cors_origins: str = "http://localhost:3000,http://localhost:5555"

    # DEV ONLY: superuser URL of the LOCAL dev database (scripts/dev_db.ps1).
    # Enables /api/v1/dev/* (reset today's check-in). Never set it elsewhere.
    dev_admin_database_url: str = ""

    # Diary model file (ml/train_compare.py output). Empty = the default path
    # backend/app/ml/models/stress_text_v1.joblib. Missing file → D is missing.
    stress_model_path: str = ""

    # M11 community is hidden for now (DECISIONS 2026-12-06): no routes unless true.
    # The code and tables stay.
    feature_community: bool = False

    # Diary topics, second step after the keywords (multilingual embeddings).
    # Downloads once into HF_HOME. Empty = keywords only.
    topic_embedder: str = "sentence-transformers/paraphrase-multilingual-MiniLM-L12-v2"

    # Voice diary (faster-whisper, CPU). The model downloads once into HF_HOME.
    whisper_model: str = "small"
    whisper_compute_type: str = "int8"
    audio_max_seconds: int = 120  # voice notes up to 2 minutes (§9.2)
    audio_max_bytes: int = 10_000_000
    audio_tmp_dir: str = ""  # empty = the system temp folder; files deleted at once
    # Speech to text cannot meet the 10 s AI target on a CPU: measured real-time
    # factor ≈ 1.2 for "small" on the dev laptop (ml/models/whisper_check_small.json),
    # so a 2-minute note needs ≈ 2.5 min. See ml/MODEL_CARD.md.
    stt_timeout_seconds: float = 180.0

    # The "day" of a check-in (one check-in per student per local day).
    app_timezone: str = "Asia/Karachi"

    # Every AI / ML call has a timeout (CLAUDE.md rule 7).
    ai_timeout_seconds: float = 10.0

    # M7 chatbot (MASTER-PLAN §9.4). fake = canned replies, no network (dev, tests).
    # gemini = Google AI Studio free tier. Model names change: set AI_MODEL in .env.
    ai_provider: str = "fake"
    ai_api_key: str = ""
    ai_model: str = ""
    # Messages a student may send to the chatbot per local day (safety-flagged
    # messages are never sent to the AI and are not counted). Starting value.
    chat_daily_limit: int = 50
    chat_history_messages: int = 12  # last N messages of the session sent as context

    @model_validator(mode="after")
    def _privacy_floor(self) -> "Settings":
        if self.admin_min_group_size < 1:
            raise ValueError("ADMIN_MIN_GROUP_SIZE must be at least 1")
        if self.admin_min_group_size < PRIVACY_FLOOR and self.app_env not in ("dev", "test"):
            raise ValueError(
                f"ADMIN_MIN_GROUP_SIZE below {PRIVACY_FLOOR} is only allowed with APP_ENV=dev"
            )
        return self

    @property
    def cors_origin_list(self) -> list[str]:
        return [o.strip() for o in self.cors_origins.split(",") if o.strip()]

    @property
    def jwks_url(self) -> str:
        return f"{self.supabase_url.rstrip('/')}/auth/v1/.well-known/jwks.json"

    @property
    def jwt_issuer(self) -> str:
        return f"{self.supabase_url.rstrip('/')}/auth/v1"


@lru_cache
def get_settings() -> Settings:
    return Settings()
