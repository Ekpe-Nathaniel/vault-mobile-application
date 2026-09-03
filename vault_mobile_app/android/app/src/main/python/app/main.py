from contextlib import asynccontextmanager
from fastapi import FastAPI, Request
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse
from fastapi.exceptions import RequestValidationError
import structlog
import time

from app.core.config import get_settings
from app.api.v1.router import api_router
from app.core.database import init_db
from app.middleware.rate_limit import RateLimitMiddleware

settings = get_settings()
logger = structlog.get_logger()


@asynccontextmanager
async def lifespan(app: FastAPI):
    logger.info(
        "VAULT API starting",
        version=settings.PROJECT_VERSION,
        environment=settings.ENVIRONMENT,
    )
    if settings.ENVIRONMENT == "development":
        await init_db()
    yield
    logger.info("VAULT API shutting down")


def create_app() -> FastAPI:
    app = FastAPI(
        title="VAULT - Secure Steganography Platform",
        description=(
            "Enterprise-grade steganography API. "
            "Encrypt and hide sensitive data inside images using "
            "AES-256-GCM encryption and LSB steganography."
        ),
        version=settings.PROJECT_VERSION,
        openapi_url=f"{settings.API_V1_PREFIX}/openapi.json",
        docs_url="/docs",
        redoc_url="/redoc",
        lifespan=lifespan,
    )

    app.add_middleware(
        CORSMiddleware,
        allow_origins=settings.CORS_ORIGINS,
        allow_credentials=True,
        allow_methods=["*"],
        allow_headers=["*"],
    )

    if settings.RATE_LIMIT_ENABLED:
        app.add_middleware(RateLimitMiddleware)

    @app.exception_handler(RequestValidationError)
    async def validation_handler(request: Request, exc: RequestValidationError):
        errors = []
        for error in exc.errors():
            field = " -> ".join(str(loc) for loc in error["loc"])
            errors.append({"field": field, "message": error["msg"]})
        return JSONResponse(status_code=422, content={"detail": "Validation error", "errors": errors})

    @app.middleware("http")
    async def log_requests(request: Request, call_next):
        start = time.time()
        response = await call_next(request)
        duration = round((time.time() - start) * 1000, 2)
        logger.info(
            "request",
            method=request.method,
            path=request.url.path,
            status=response.status_code,
            duration_ms=duration,
        )
        return response

    app.include_router(api_router, prefix=settings.API_V1_PREFIX)

    @app.get("/health", tags=["Health"], summary="Health check")
    async def health_check():
        return {
            "status": "healthy",
            "version": settings.PROJECT_VERSION,
            "environment": settings.ENVIRONMENT,
        }

    @app.get("/", tags=["Root"])
    async def root():
        return {
            "name": "VAULT",
            "version": settings.PROJECT_VERSION,
            "docs": "/docs",
            "api": settings.API_V1_PREFIX,
        }

    return app


app = create_app()
