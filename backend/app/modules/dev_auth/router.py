"""DEV ONLY: POST /api/v1/dev-auth/signup, /signup-counselor, /login and /test-student.

Mounted only when dev_tools_enabled() is true (APP_ENV=dev AND a localhost
DEV_ADMIN_DATABASE_URL) and a local SUPABASE_JWT_SECRET is set. These routes
are open (no token: they GIVE the token) — DEV_PUBLIC_PATHS lists them, and the
dev-mode "no open doors" test allows exactly these and nothing else.
"""

from typing import Annotated

from fastapi import APIRouter, Depends, Response
from pydantic import BaseModel, Field, field_validator

from app.core.config import Settings, get_settings
from app.core.credentials import (
    is_valid_email,
    is_valid_name,
    normalize_email,
    normalize_name,
    password_problem,
    profile_problem,
)
from app.core.errors import AppError
from app.modules.dev.router import dev_tools_enabled
from app.modules.dev_auth import service
from app.modules.dev_auth.service import DevAuthStore, EmailTaken

DEV_PUBLIC_PATHS = {
    "/api/v1/dev-auth/signup",
    "/api/v1/dev-auth/signup-counselor",
    "/api/v1/dev-auth/login",
    "/api/v1/dev-auth/test-student",
    # needs the current password (like the login); dev only
    "/api/v1/dev-auth/change-password",
}


def dev_auth_enabled(settings: Settings) -> bool:
    return dev_tools_enabled(settings) and bool(settings.supabase_jwt_secret)


def get_store() -> DevAuthStore:
    return DevAuthStore(get_settings().dev_admin_database_url)


Store = Annotated[DevAuthStore, Depends(get_store)]

router = APIRouter(prefix="/api/v1/dev-auth", tags=["dev-auth"])


def _check_new_account(email: str, password: str) -> None:
    """Sign-up rules (same as the app): a proper email and a strong-enough
    password. Clear codes, so the app can show its own translated text."""
    if not is_valid_email(email):
        raise AppError(422, "invalid_email", "Enter a valid email, like name@example.com.")
    problem = password_problem(password)
    if problem:
        raise AppError(422, "weak_password", problem)


class SignUpIn(BaseModel):
    """Any valid email (normal addresses like @gmail.com are fine for the
    demo; DECISIONS 2026-12-07). Email and password rules: _check_new_account;
    name, age and department: profile_problem (the same rules as the app and
    the Supabase sign-up trigger, DECISIONS 2026-12-09)."""

    full_name: str = Field(max_length=200)
    email: str = Field(max_length=254)
    age: int
    department: str = Field(max_length=40)
    password: str = Field(max_length=200)
    consent: bool

    @field_validator("full_name")
    @classmethod
    def _name(cls, v: str) -> str:
        return normalize_name(v)

    @field_validator("department")
    @classmethod
    def _dept(cls, v: str) -> str:
        return v.strip()

    @field_validator("email")
    @classmethod
    def _norm(cls, v: str) -> str:
        return normalize_email(v)


class CounselorSignUpIn(BaseModel):
    """A counselor account starts UNVERIFIED: the admin checks it first (rule 11).
    Any valid email (counselors need not have a university address)."""

    full_name: str = Field(max_length=200)
    email: str = Field(max_length=254)
    title: str = Field(min_length=2, max_length=120, description="qualification / title")
    fee_pkr: int = Field(ge=0, le=100000, description="0 = free")
    password: str = Field(max_length=200)
    consent: bool

    @field_validator("full_name")
    @classmethod
    def _name(cls, v: str) -> str:
        return normalize_name(v)

    @field_validator("title")
    @classmethod
    def _strip(cls, v: str) -> str:
        v = v.strip()
        if len(v) < 2:
            raise ValueError("Too short.")
        return v

    @field_validator("email")
    @classmethod
    def _norm(cls, v: str) -> str:
        return normalize_email(v)


class LoginIn(BaseModel):
    email: str = Field(max_length=254)
    password: str = Field(min_length=1, max_length=200)

    @field_validator("email")
    @classmethod
    def _norm(cls, v: str) -> str:
        return normalize_email(v)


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
    problem = profile_problem(body.full_name, body.age, body.department)
    if problem:
        raise AppError(422, problem[0], problem[1])
    _check_new_account(body.email, body.password)
    if not body.consent:
        raise AppError(422, "consent_required", "Please agree to the terms to create an account.")
    try:
        account = await store.create(
            email=body.email,
            full_name=body.full_name,
            age=body.age,
            department=body.department,
            password_hash=service.hash_password(body.password),
        )
    except EmailTaken:
        raise AppError(409, "email_taken", "An account with this email already exists.") from None
    return _session(account)


@router.post("/signup-counselor", status_code=201)
async def signup_counselor(body: CounselorSignUpIn, store: Store) -> dict:
    if not is_valid_name(body.full_name):
        raise AppError(422, "invalid_name", "Please enter your name using letters only.")
    _check_new_account(body.email, body.password)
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
    if not is_valid_email(body.email):
        raise AppError(422, "invalid_email", "Enter a valid email, like name@example.com.")
    account = await store.find(body.email)
    if account is None:
        raise AppError(401, "unknown_email", "No account uses this email.")
    if not service.check_password(body.password, account.password_hash):
        raise AppError(401, "wrong_password", "The password is not correct.")
    if account.status != "active":
        raise AppError(403, "account_suspended", "This account is not active.")
    return _session(account)


class ChangePasswordIn(BaseModel):
    email: str = Field(max_length=254)
    current_password: str = Field(min_length=1, max_length=200)
    new_password: str = Field(min_length=1, max_length=200)

    @field_validator("email")
    @classmethod
    def _norm(cls, v: str) -> str:
        return normalize_email(v)


@router.post("/change-password", status_code=204)
async def change_password(body: ChangePasswordIn, store: Store) -> Response:
    """Dev twin of Supabase "change password": the current one must be right."""
    account = await store.find(body.email)
    if account is None or not service.check_password(body.current_password, account.password_hash):
        raise AppError(401, "wrong_password", "The current password is not correct.")
    problem = password_problem(body.new_password)
    if problem:
        raise AppError(422, "weak_password", problem)
    if body.new_password == body.current_password:
        raise AppError(422, "same_password", "Choose a password you have not used here.")
    await store.set_password(body.email, service.hash_password(body.new_password))
    return Response(status_code=204)


@router.post("/test-student")
async def test_student(store: Store) -> dict:
    account = await store.test_student()
    if account is None:
        raise AppError(
            404, "test_student_missing", "Run scripts/dev_db.ps1 to create the test student."
        )
    return _session(account)
