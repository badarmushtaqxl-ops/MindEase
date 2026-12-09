"""MindEase API entry point: `uvicorn app.main:app --reload` (run from backend/)."""

import asyncio
from contextlib import asynccontextmanager

from fastapi import APIRouter, Depends, FastAPI
from fastapi.middleware.cors import CORSMiddleware

from app.core.config import get_settings
from app.core.deps import CurrentUser, current_user
from app.core.errors import install_error_handlers
from app.ml import loading
from app.modules.account.router import router as account_router
from app.modules.admin.router import router as admin_router
from app.modules.appointments.router import (
    appointments_router,
    consents_router,
    counselor_router,
    counselors_router,
    notifications_router,
)
from app.modules.chat.router import router as chat_router
from app.modules.community.router import admin_router as community_admin_router
from app.modules.community.router import router as community_router
from app.modules.content.router import breathing_router
from app.modules.content.router import router as content_router
from app.modules.dev.router import dev_tools_enabled
from app.modules.dev.router import router as dev_router
from app.modules.dev_auth.router import dev_auth_enabled
from app.modules.dev_auth.router import router as dev_auth_router
from app.modules.diary.router import router as diary_router
from app.modules.explain.router import router as explain_router
from app.modules.habits.router import router as habits_router
from app.modules.profile.router import router as profile_router
from app.modules.questionnaire.router import router as questionnaire_router
from app.modules.results.router import router as results_router

# Routes that may be called without a token (CLAUDE.md rule 10). The
# "no open doors" test fails if any other route answers without one.
PUBLIC_PATHS = {
    "/health",
    "/api/v1/payments/polar/webhook",
    "/api/v1/content/public",
}

me_router = APIRouter(prefix="/api/v1", tags=["auth"])


@me_router.get("/me")
async def me(user: CurrentUser = Depends(current_user)) -> dict:
    """Who am I? The app calls this after login to route to the right portal."""
    return {
        "id": str(user.id),
        "role": user.role,
        "preferred_language": user.preferred_language,
        "full_name": user.full_name,
    }


@asynccontextmanager
async def lifespan(_app: FastAPI):
    # Load the diary model in the background at start-up (§9.3) so the first
    # diary is not slow. Not in tests (they use a fake model).
    if get_settings().app_env != "test":
        # ONE worker thread, models one after another (diary model, topic
        # embedder, Whisper): two threads importing torch at once crashed.
        asyncio.get_running_loop().run_in_executor(None, loading.warm_up_all)
    yield


def create_app() -> FastAPI:
    settings = get_settings()
    app = FastAPI(title="MindEase API", version="0.1.0", lifespan=lifespan)
    install_error_handlers(app)
    app.add_middleware(
        CORSMiddleware,
        allow_origins=settings.cors_origin_list,
        allow_credentials=False,
        allow_methods=["*"],
        allow_headers=["Authorization", "Content-Type"],
    )

    @app.get("/health", tags=["health"])
    async def health() -> dict:
        return {"status": "ok"}

    app.include_router(me_router)
    app.include_router(profile_router)
    app.include_router(account_router)
    # Module routers are included here as they are built.
    app.include_router(questionnaire_router)
    app.include_router(diary_router)
    app.include_router(explain_router)
    app.include_router(chat_router)
    app.include_router(habits_router)  # M3
    app.include_router(results_router)  # combined result + trends (scoring, M4 chart)
    app.include_router(content_router)  # M6
    app.include_router(breathing_router)
    app.include_router(counselors_router)  # M9
    app.include_router(appointments_router)
    app.include_router(consents_router)
    app.include_router(counselor_router)
    app.include_router(notifications_router)
    app.include_router(admin_router)  # M10 (counts only)
    if settings.feature_community:  # hidden for now; code and tables stay
        app.include_router(community_router)
        app.include_router(community_admin_router)
    if dev_tools_enabled(settings):
        app.include_router(dev_router)
    if dev_auth_enabled(settings):  # DEV ONLY login (no Supabase yet)
        app.include_router(dev_auth_router)
    return app


app = create_app()
