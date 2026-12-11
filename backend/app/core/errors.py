"""One error shape for every response (MASTER-PLAN §19):

    { "error": { "code": "not_logged_in", "message": "Please log in." } }

The app translates the message from `code`; the backend message is English.
"""

from fastapi import FastAPI, Request
from fastapi.exceptions import RequestValidationError
from fastapi.responses import JSONResponse
from starlette.exceptions import HTTPException as StarletteHTTPException


class AppError(Exception):
    def __init__(
        self,
        status_code: int,
        code: str,
        message: str,
        headers: dict[str, str] | None = None,
    ) -> None:
        super().__init__(message)
        self.status_code = status_code
        self.code = code
        self.message = message
        self.headers = headers


def _body(code: str, message: str) -> dict:
    return {"error": {"code": code, "message": message}}


_DEFAULT_CODES = {
    400: "bad_request",
    401: "not_logged_in",
    403: "forbidden",
    404: "not_found",
    405: "method_not_allowed",
    409: "conflict",
    422: "validation_error",
    429: "rate_limited",
    503: "service_busy",
}


def install_error_handlers(app: FastAPI) -> None:
    @app.exception_handler(AppError)
    async def _app_error(_req: Request, exc: AppError) -> JSONResponse:
        return JSONResponse(
            _body(exc.code, exc.message), status_code=exc.status_code, headers=exc.headers
        )

    @app.exception_handler(StarletteHTTPException)
    async def _http_error(_req: Request, exc: StarletteHTTPException) -> JSONResponse:
        code = _DEFAULT_CODES.get(exc.status_code, "error")
        return JSONResponse(
            _body(code, str(exc.detail)),
            status_code=exc.status_code,
            headers=getattr(exc, "headers", None),
        )

    @app.exception_handler(RequestValidationError)
    async def _validation_error(_req: Request, exc: RequestValidationError) -> JSONResponse:
        # Field names only — never echo the submitted values (they may be diary text).
        errors = exc.errors()
        fields = [".".join(str(p) for p in e.get("loc", ())) for e in errors]
        return JSONResponse(
            _body("validation_error", _clear_message(errors, fields)),
            status_code=422,
        )


def _clear_message(errors: list, fields: list[str]) -> str:
    """A plain sentence for the common cases (too long, empty); never the value."""
    if len(errors) == 1:
        e, name = errors[0], fields[0].split(".")[-1]
        ctx = e.get("ctx") or {}
        if e.get("type") == "string_too_long" and "max_length" in ctx:
            return f"The {name} is too long: at most {ctx['max_length']} characters."
        if e.get("type") == "string_too_short" or "empty" in str(e.get("msg", "")):
            return f"The {name} is empty. Please write something first."
    return "Invalid fields: " + ", ".join(fields)
