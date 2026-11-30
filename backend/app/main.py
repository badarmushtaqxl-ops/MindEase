"""MindEase API entry point: `uvicorn app.main:app --reload` (run from backend/)."""

from fastapi import APIRouter, Depends, FastAPI
from fastapi.middleware.cors import CORSMiddleware

from app.core.config import get_settings
from app.core.deps import CurrentUser, current_user
from app.core.errors import install_error_handlers
from app.modules.dev.router import dev_tools_enabled
from app.modules.dev.router import router as dev_router
from app.modules.questionnaire.router import router as questionnaire_router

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
    }


def create_app() -> FastAPI:
    settings = get_settings()
    app = FastAPI(title="MindEase API", version="0.1.0")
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
    # Module routers are included here as they are built.
    app.include_router(questionnaire_router)
    if dev_tools_enabled(settings):
        app.include_router(dev_router)
    return app


app = create_app()
