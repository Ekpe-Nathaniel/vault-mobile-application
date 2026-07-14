from __future__ import annotations

import time
from collections import defaultdict
from dataclasses import dataclass, field
from typing import Callable

from fastapi import Request, Response
from starlette.middleware.base import BaseHTTPMiddleware, RequestResponseEndpoint
import structlog

logger = structlog.get_logger()


@dataclass
class RateLimitRule:
    max_requests: int
    window_seconds: int
    block_duration_seconds: int = 0


@dataclass
class ClientBucket:
    timestamps: list[float] = field(default_factory=list)
    blocked_until: float = 0.0


class RateLimitMiddleware(BaseHTTPMiddleware):
    def __init__(
        self,
        app,
        rules: dict[str, RateLimitRule] | None = None,
        default_rule: RateLimitRule | None = None,
        key_func: Callable[[Request], str] | None = None,
    ):
        super().__init__(app)
        self._rules = rules or self._default_rules()
        self._default_rule = default_rule or RateLimitRule(max_requests=100, window_seconds=60)
        self._key_func = key_func or self._default_key
        self._buckets: dict[str, ClientBucket] = defaultdict(ClientBucket)
        self._last_cleanup = time.time()

    @staticmethod
    def _default_key(request: Request) -> str:
        forwarded = request.headers.get("X-Forwarded-For")
        if forwarded:
            return forwarded.split(",")[0].strip()
        if request.client:
            return request.client.host
        return "unknown"

    @staticmethod
    def _default_rules() -> dict[str, RateLimitRule]:
        return {
            "/api/v1/auth/login": RateLimitRule(max_requests=5, window_seconds=300, block_duration_seconds=900),
            "/api/v1/auth/signup": RateLimitRule(max_requests=3, window_seconds=3600),
            "/api/v1/auth/forgot-password": RateLimitRule(max_requests=3, window_seconds=3600),
            "/api/v1/auth/refresh": RateLimitRule(max_requests=20, window_seconds=300),
            "/api/v1/vault/encode": RateLimitRule(max_requests=10, window_seconds=300),
            "/api/v1/vault/decode": RateLimitRule(max_requests=20, window_seconds=300),
        }

    def _cleanup_old_entries(self):
        now = time.time()
        if now - self._last_cleanup < 60:
            return
        self._last_cleanup = now
        expired_keys = []
        for key, bucket in self._buckets.items():
            bucket.timestamps = [t for t in bucket.timestamps if now - t < 3600]
            if not bucket.timestamps and now > bucket.blocked_until:
                expired_keys.append(key)
        for key in expired_keys:
            del self._buckets[key]

    def _get_rule(self, path: str) -> RateLimitRule:
        for pattern, rule in self._rules.items():
            if path.startswith(pattern):
                return rule
        return self._default_rule

    async def dispatch(self, request: Request, call_next: RequestResponseEndpoint) -> Response:
        self._cleanup_old_entries()
        client_key = self._key_func(request)
        path = request.url.path
        rule = self._get_rule(path)
        bucket_key = f"{client_key}:{path}"
        bucket = self._buckets[bucket_key]
        now = time.time()

        if now < bucket.blocked_until:
            retry_after = int(bucket.blocked_until - now) + 1
            logger.warning("rate_limit_blocked", client=client_key, path=path)
            return Response(
                content='{"detail":"Rate limit exceeded. Try again later."}',
                status_code=429,
                media_type="application/json",
                headers={"Retry-After": str(retry_after)},
            )

        window_start = now - rule.window_seconds
        bucket.timestamps = [t for t in bucket.timestamps if t > window_start]

        if len(bucket.timestamps) >= rule.max_requests:
            if rule.block_duration_seconds > 0:
                bucket.blocked_until = now + rule.block_duration_seconds
            logger.warning("rate_limit_exceeded", client=client_key, path=path, count=len(bucket.timestamps))
            retry_after = rule.window_seconds if rule.block_duration_seconds == 0 else rule.block_duration_seconds
            return Response(
                content='{"detail":"Rate limit exceeded. Too many requests."}',
                status_code=429,
                media_type="application/json",
                headers={"Retry-After": str(retry_after)},
            )

        bucket.timestamps.append(now)
        response = await call_next(request)
        remaining = rule.max_requests - len(bucket.timestamps)
        response.headers["X-RateLimit-Limit"] = str(rule.max_requests)
        response.headers["X-RateLimit-Remaining"] = str(max(0, remaining))
        response.headers["X-RateLimit-Reset"] = str(int(now + rule.window_seconds))
        return response
