"""CLAUDE.md rule 10: every route except the public list needs a valid token.

This walks EVERY route in the app's OpenAPI schema (the full list with
prefixes, the same list /docs shows), so a new route that forgets the auth
dependency makes this test fail. Rule for the team: never hide a route with
include_in_schema=False — this test would not see it.
"""

import re

from app.main import PUBLIC_PATHS

HTTP_METHODS = {"get", "post", "put", "patch", "delete"}


def _fill_path(path: str) -> str:
    # /api/v1/checkins/{id}/answers/{qid} → real-looking values
    return re.sub(r"\{[^}]+\}", "00000000-0000-0000-0000-000000000000", path)


def test_every_non_public_route_needs_a_token(app, client):
    checked = []
    for path, operations in app.openapi()["paths"].items():
        if path in PUBLIC_PATHS:
            continue
        for method in operations.keys() & HTTP_METHODS:
            r = client.request(method.upper(), _fill_path(path))
            assert r.status_code == 401, (
                f"{method.upper()} {path} answered {r.status_code} without a token"
            )
            checked.append(f"{method.upper()} {path}")
    assert "GET /api/v1/me" in checked


def test_public_routes_are_only_the_allowed_ones(app):
    paths = set(app.openapi()["paths"])
    assert paths & PUBLIC_PATHS <= {
        "/health",
        "/api/v1/payments/polar/webhook",
        "/api/v1/content/public",
        "/metrics",
    }
