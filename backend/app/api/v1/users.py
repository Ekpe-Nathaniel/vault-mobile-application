from fastapi import APIRouter, Depends, HTTPException, Request, status
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select
import structlog

from app.core.database import get_db
from app.core.security import (
    verify_token,
    verify_password,
    hash_password,
    validate_password_strength,
    validate_username,
    credentials_exception,
)
from app.models import User, RefreshToken, AuditLog
from app.schemas.user import UserResponse, UserProfileUpdate, ChangePasswordRequest
from app.schemas.common import MessageResponse

logger = structlog.get_logger()

router = APIRouter()


async def get_current_user(
    request: Request, db: AsyncSession = Depends(get_db)
) -> User:
    auth_header = request.headers.get("Authorization")
    if not auth_header or not auth_header.startswith("Bearer "):
        raise credentials_exception()
    token = auth_header.split(" ")[1]
    payload = verify_token(token)
    user_id = payload.get("sub")
    if user_id is None:
        raise credentials_exception()
    result = await db.execute(select(User).where(User.id == user_id))
    user = result.scalar_one_or_none()
    if user is None or not user.is_active:
        raise credentials_exception()
    return user


def _create_audit(
    db: AsyncSession,
    user_id: str,
    action: str,
    resource_type: str | None = None,
    resource_id: str | None = None,
    request: Request | None = None,
) -> AuditLog:
    log = AuditLog(
        user_id=user_id,
        action=action,
        resource_type=resource_type,
        resource_id=resource_id,
        ip_address=request.client.host if request and request.client else None,
        user_agent=request.headers.get("user-agent") if request else None,
    )
    db.add(log)
    return log


@router.get("/me", response_model=UserResponse)
async def get_profile(
    current_user: User = Depends(get_current_user),
) -> UserResponse:
    return UserResponse.model_validate(current_user)


@router.put("/me", response_model=UserResponse)
async def update_profile(
    payload: UserProfileUpdate,
    request: Request,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
) -> UserResponse:
    update_data = payload.model_dump(exclude_unset=True)

    if "username" in update_data:
        new_username = update_data["username"]
        if new_username != current_user.username:
            validate_username(new_username)
            existing = await db.execute(
                select(User).where(
                    User.username == new_username, User.id != current_user.id
                )
            )
            if existing.scalar_one_or_none() is not None:
                raise HTTPException(
                    status_code=status.HTTP_409_CONFLICT,
                    detail="Username already taken",
                )

    for field, value in update_data.items():
        setattr(current_user, field, value)

    _create_audit(
        db,
        current_user.id,
        action="profile_updated",
        resource_type="user",
        resource_id=current_user.id,
        request=request,
    )

    await db.commit()
    await db.refresh(current_user)

    logger.info("profile_updated", user_id=current_user.id)
    return UserResponse.model_validate(current_user)


@router.post("/change-password", response_model=MessageResponse)
async def change_password(
    payload: ChangePasswordRequest,
    request: Request,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
) -> MessageResponse:
    if not current_user.hashed_password:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Cannot change password for OAuth accounts",
        )
    if not verify_password(payload.current_password, current_user.hashed_password):
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Current password is incorrect",
        )

    validate_password_strength(payload.new_password)

    current_user.hashed_password = hash_password(payload.new_password)

    refresh_tokens = await db.execute(
        select(RefreshToken).where(RefreshToken.user_id == current_user.id)
    )
    for token in refresh_tokens.scalars().all():
        await db.delete(token)

    _create_audit(
        db,
        current_user.id,
        action="password_changed",
        resource_type="user",
        resource_id=current_user.id,
        request=request,
    )

    await db.commit()

    logger.info("password_changed", user_id=current_user.id)
    return MessageResponse(
        message="Password changed successfully. Please log in again."
    )


@router.delete("/me", response_model=MessageResponse)
async def delete_account(
    request: Request,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
) -> MessageResponse:
    password = request.headers.get("X-Account-Password")
    if not password:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Password required for account deletion.",
        )

    if not current_user.hashed_password or not verify_password(
        password, current_user.hashed_password
    ):
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Incorrect password",
        )

    current_user.is_active = False

    refresh_tokens = await db.execute(
        select(RefreshToken).where(RefreshToken.user_id == current_user.id)
    )
    for token in refresh_tokens.scalars().all():
        await db.delete(token)

    _create_audit(
        db,
        current_user.id,
        action="account_deleted",
        resource_type="user",
        resource_id=current_user.id,
        request=request,
    )

    await db.commit()

    logger.info("account_deleted", user_id=current_user.id)
    return MessageResponse(message="Account deleted successfully")
