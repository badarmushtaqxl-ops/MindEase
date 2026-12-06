"""DEV ONLY: POST /api/v1/dev-auth/signup, /signup-counselor, /login and /test-student.

Mounted only when dev_tools_enabled() is true (APP_ENV=dev AND a localhost
DEV_ADMIN_DATABASE_URL) and a local SUPABASE_JWT_SECRET is set. These routes
are open (no token: they GIVE the token) — DEV_PUBLIC_PATHS lists them, and the
dev-mode "no open doors" test allows exactly these and nothing else.
"""

from typing import Annotated

from fastapi import APIRouter, Depends
from pydantic import BaseModel, Field, field_validator

from app.core.config import Settings, get_settings
from app.core.errors import AppError
from app.modules.dev.router import dev_tools_enabled
from app.modules.dev_auth import service
from app.modules.dev_auth.service import DevAuthStore, EmailTaken

DEV_PUBLIC_PATHS = {
    "/api/v1/dev-auth/signup",
    "/api/v1/dev-auth/signup-counselor",
    "/api/v1/dev-auth/login",
    "/api/v1/dev-auth/test-student",
}


def dev_auth_enabled(settings: Settings) -> bool:
    return dev_tools_enabled(settings) and bool(settings.supabase_jwt_secret)


def get_store() -> DevAuthStore:
    return DevAuthStore(get_settings().dev_admin_database_url)


Store = Annotated[DevAuthStore, Depends(get_store)]

router = APIRouter(prefix="/api/v1/dev-auth", tags=["dev-auth"])


def _email(v: str) -> str:
    v = v.strip().lower()
    if not (2 < len(v) <= 200 and "@" in v and " " not in v):
        raise ValueError("Enter a valid email.")
    return v


class SignUpIn(BaseModel):
    full_name: str = Field(min_length=2, max_length=80)
    email: str
    department: str = Field(min_length=2, max_length=80)
    # bcrypt reads at most 72 bytes: longer passwords are refused, never cut.
    password: str = Field(min_length=8, max_length=72)
    consent: bool

    @field_validator("full_name", "department")
    @classmethod
    def _strip(cls, v: str) -> str:
        v = v.strip()
        if len(v) < 2:
            raise ValueError("Too short.")
        return v

    @field_validator("email")
    @classmethod
    def _uni(cls, v: str) -> str:
        v = _email(v)
        if not service.is_university_email(v):
            raise ValueError("Use your university email.")
        return v

    @field_validator("password")
    @classmethod
    def _bytes(cls, v: str) -> str:
        if len(v.encode()) > 72:
            raise ValueError("Password is too long.")
        return v


class CounselorSignUpIn(BaseModel):
    """A counselor account starts UNVERIFIED: the admin checks it first (rule 11).
    Any valid email (counselors need not have a university address)."""

    full_name: str = Field(min_length=2, max_length=80)
    email: str
    title: str = Field(min_length=2, max_length=120, description="qualification / title")
    fee_pkr: int = Field(ge=0, le=100000, description="0 = free")
    password: str = Field(min_length=8, max_length=72)
    consent: bool

    @field_validator("full_name", "title")
    @classmethod
    def _strip(cls, v: str) -> str:
        v = v.strip()
        if len(v) < 2:
            raise ValueError("Too short.")
        return v

    @field_validator("email")
    @classmethod
    def _norm(cls, v: str) -> str:
        return _email(v)

    @field_validator("password")
    @classmethod
    def _bytes(cls, v: str) -> str:
        if len(v.encode()) > 72:
            raise ValueError("Password is too long.")
        return v


class LoginIn(BaseModel):
    email: str
    password: str = Field(min_length=1, max_length=200)

    @field_validator("email")
    @classmethod
    def _norm(cls, v: str) -> str:
        return _email(v)


def _session(account: service.Account) -> dict:
    token = service.make_token(
        account.id, account.email or None, get_settings().supabase_jwt_secret
    )
    return {
        "access_token": token,
        "token_type": "bearer",
        "expires_in": service.TOKEN_SECONDS,
        "user": {
            "id": str(account.id),
            "email": account.email,
            "full_name": account.full_name,
            "role": account.role,
        },
    }


@router.post("/signup", status_code=201)
async def signup(body: SignUpIn, store: Store) -> dict:
    if not body.consent:
        raise AppError(422, "consent_required", "Please agree to the terms to create an account.")
    try:
        account = await store.create(
            email=body.email,
            full_name=body.full_name,
            department=body.department,
            password_hash=service.hash_password(body.password),
        )
    except EmailTaken:
        raise AppError(409, "email_taken", "An account with this email already exists.") from None
    return _session(account)


@router.post("/signup-counselor", status_code=201)
async def signup_counselor(body: CounselorSignUpIn, store: Store) -> dict:
    if not body.consent:
        raise AppError(422, "consent_required", "Please agree to the terms to create an account.")
    try:
        account = await store.create_counselor(
            email=body.email,
            full_name=body.full_name,
            title=body.title,
            fee_pkr=body.fee_pkr,
            password_hash=service.hash_password(body.password),
        )
    except EmailTaken:
        raise AppError(409, "email_taken", "An account with this email already exists.") from None
    return _session(account)


@router.post("/login")
async def login(body: LoginIn, store: Store) -> dict:
    account = await store.find(body.email)
    if account is None:
        raise AppError(401, "unknown_email", "No account uses this email.")
    if not service.check_password(body.password, account.password_hash):
        raise AppError(401, "wrong_password", "The password is not correct.")
    if account.status != "active":
        raise AppError(403, "account_suspended", "This account is not active.")
    return _session(account)


@router.post("/test-student")
async def test_student(store: Store) -> dict:
    account = await store.test_student()
    if account is None:
        raise AppError(
            404, "test_student_missing", "Run scripts/dev_db.ps1 to create the test student."
        )
    return _session(account)
