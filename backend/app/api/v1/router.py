from fastapi import APIRouter

from app.api.v1 import auth, vault, users

api_router = APIRouter()
api_router.include_router(auth.router, prefix="/auth", tags=["Authentication"])
api_router.include_router(users.router, prefix="/users", tags=["Users"])
api_router.include_router(vault.router, prefix="/vault", tags=["Vault"])
