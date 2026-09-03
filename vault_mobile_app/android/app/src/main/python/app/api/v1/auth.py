from datetime import datetime, timedelta, timezone

from fastapi import APIRouter, Depends, HTTPException, Request, status
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select
import structlog

from app.core.database import get_db
from app.core.config import get_settings
from app.core.security import (
    create_access_token, create_refresh_token, verify_password,
    hash_password, verify_token, generate_token_urlsafe,
    validate_password_strength, validate_username, credentials_exception,
)
from app.models import User, RefreshToken, EmailVerificationToken, PasswordResetToken, AuditLog
from app.schemas.auth import (
    LoginRequest, SignupRequest, TokenResponse, RefreshTokenRequest,
    ForgotPasswordRequest, ResetPasswordRequest, VerifyEmailRequest, GoogleAuthRequest,
)
from app.schemas.common import MessageResponse
from app.services.email import send_verification_email, send_password_reset_email, send_welcome_email

router = APIRouter()
logger = structlog.get_logger()
settings = get_settings()


async def _create_audit_log(
    db: AsyncSession,
    *,
    user_id: str,
    action: str,
    resource_type: str | None = None,
    resource_id: str | None = None,
    request: Request | None = None,
) -> AuditLog:
    ip_address: str | None = None
    user_agent: str | None = None
    if request:
        ip_address = request.client.host if request.client else None
        user_agent = request.headers.get("user-agent")
    log_entry = AuditLog(
        user_id=user_id,
        action=action,
        resource_type=resource_type,
        resource_id=resource_id,
        ip_address=ip_address,
        user_agent=user_agent,
    )
    db.add(log_entry)
    await db.flush()
    return log_entry


async def _create_token_pair(
    db: AsyncSession,
    user: User,
    request: Request | None = None,
) -> TokenResponse:
    access_token = create_access_token(user.id)
    refresh_token = create_refresh_token(user.id)
    device_info: str | None = None
    if request:
        device_info = request.headers.get("user-agent")
    db_refresh = RefreshToken(
        token=refresh_token,
        user_id=user.id,
        expires_at=datetime.now(timezone.utc) + timedelta(days=settings.REFRESH_TOKEN_EXPIRE_DAYS),
        device_info=device_info,
    )
    db.add(db_refresh)
    await db.flush()
    return TokenResponse(access_token=access_token, refresh_token=refresh_token)


@router.post("/signup", response_model=TokenResponse, status_code=status.HTTP_201_CREATED)
async def signup(
    body: SignupRequest,
    request: Request,
    db: AsyncSession = Depends(get_db),
) -> TokenResponse:
    validate_password_strength(body.password)
    validate_username(body.username)

    existing_email = await db.execute(select(User).where(User.email == body.email))
    if existing_email.scalar_one_or_none():
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="Email already registered",
        )

    existing_username = await db.execute(select(User).where(User.username == body.username))
    if existing_username.scalar_one_or_none():
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="Username already taken",
        )

    try:
        hashed = hash_password(body.password)
    except Exception:
        logger.error("password_hash_error")
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail="Account creation failed. Please try again.",
        )

    user = User(
        email=body.email,
        username=body.username,
        hashed_password=hashed,
        full_name=body.full_name,
    )
    db.add(user)
    await db.flush()

    token_value = generate_token_urlsafe(48)
    verification_token = EmailVerificationToken(
        token=token_value,
        user_id=user.id,
        expires_at=datetime.now(timezone.utc) + timedelta(hours=24),
    )
    db.add(verification_token)
    await db.flush()

    logger.info("user_signup", user_id=user.id, email=user.email)

    await _create_audit_log(db, user_id=user.id, action="signup", request=request)

    token_response = await _create_token_pair(db, user, request)

    await _create_audit_log(
        db, user_id=user.id, action="auto_login_after_signup", request=request,
    )

    await send_verification_email(user.email, token_value, user.username)

    logger.info("signup_complete", user_id=user.id)
    return token_response


@router.post("/login", response_model=TokenResponse)
async def login(
    body: LoginRequest,
    request: Request,
    db: AsyncSession = Depends(get_db),
) -> TokenResponse:
    result = await db.execute(select(User).where(User.email == body.email))
    user = result.scalar_one_or_none()

    if not user or not user.hashed_password:
        raise credentials_exception()

    try:
        password_valid = verify_password(body.password, user.hashed_password)
    except Exception:
        logger.error("password_verify_error", user_id=user.id)
        raise credentials_exception()

    if not password_valid:
        await _create_audit_log(
            db,
            user_id=user.id,
            action="login_failed",
            resource_type="auth",
            request=request,
        )
        raise credentials_exception()

    if not user.is_active:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Account is deactivated",
        )

    token_response = await _create_token_pair(db, user, request)

    logger.info("user_login", user_id=user.id, email=user.email)

    await _create_audit_log(db, user_id=user.id, action="login", request=request)

    return token_response


@router.post("/refresh", response_model=TokenResponse)
async def refresh_token(
    body: RefreshTokenRequest,
    request: Request,
    db: AsyncSession = Depends(get_db),
) -> TokenResponse:
    payload = verify_token(body.refresh_token)
    if payload.get("type") != "refresh":
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid token type",
        )

    result = await db.execute(
        select(RefreshToken).where(RefreshToken.token == body.refresh_token)
    )
    db_token = result.scalar_one_or_none()

    if not db_token:
        raise credentials_exception()

    if db_token.is_revoked:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Refresh token has been revoked",
        )

    if db_token.expires_at.replace(tzinfo=timezone.utc) < datetime.now(timezone.utc):
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Refresh token has expired",
        )

    user_result = await db.execute(select(User).where(User.id == db_token.user_id))
    user = user_result.scalar_one_or_none()
    if not user or not user.is_active:
        raise credentials_exception()

    db_token.is_revoked = True
    await db.flush()

    token_response = await _create_token_pair(db, user, request)

    logger.info("token_refreshed", user_id=user.id)

    await _create_audit_log(db, user_id=user.id, action="token_refresh", request=request)

    return token_response


@router.post("/logout", response_model=MessageResponse)
async def logout(
    body: RefreshTokenRequest,
    request: Request,
    db: AsyncSession = Depends(get_db),
) -> MessageResponse:
    result = await db.execute(
        select(RefreshToken).where(RefreshToken.token == body.refresh_token)
    )
    db_token = result.scalar_one_or_none()

    if not db_token:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Refresh token not found",
        )

    db_token.is_revoked = True
    await db.flush()

    logger.info("user_logout", user_id=db_token.user_id)

    await _create_audit_log(
        db, user_id=db_token.user_id, action="logout", request=request,
    )

    return MessageResponse(message="Successfully logged out")


@router.post("/verify-email", response_model=MessageResponse)
async def verify_email(
    body: VerifyEmailRequest,
    db: AsyncSession = Depends(get_db),
) -> MessageResponse:
    result = await db.execute(
        select(EmailVerificationToken).where(EmailVerificationToken.token == body.token)
    )
    token_record = result.scalar_one_or_none()

    if not token_record:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Verification token not found",
        )

    if token_record.is_used:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Verification token has already been used",
        )

    if token_record.expires_at.replace(tzinfo=timezone.utc) < datetime.now(timezone.utc):
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Verification token has expired",
        )

    user_result = await db.execute(select(User).where(User.id == token_record.user_id))
    user = user_result.scalar_one_or_none()
    if not user:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="User not found",
        )

    user.is_verified = True
    token_record.is_used = True
    await db.flush()

    logger.info("email_verified", user_id=user.id)

    await _create_audit_log(
        db, user_id=user.id, action="email_verified", resource_type="user",
    )

    return MessageResponse(message="Email verified successfully")


@router.post("/forgot-password", response_model=MessageResponse)
async def forgot_password(
    body: ForgotPasswordRequest,
    db: AsyncSession = Depends(get_db),
) -> MessageResponse:
    result = await db.execute(select(User).where(User.email == body.email))
    user = result.scalar_one_or_none()

    if not user:
        logger.info("password_reset_requested_nonexistent_email", email=body.email)
        return MessageResponse(
            message="If the email exists, a reset link has been sent"
        )

    token_value = generate_token_urlsafe(48)
    reset_token = PasswordResetToken(
        token=token_value,
        user_id=user.id,
        expires_at=datetime.now(timezone.utc) + timedelta(hours=1),
    )
    db.add(reset_token)
    await db.flush()

    if settings.ENVIRONMENT == "development":
        logger.info("password_reset_token_dev", user_id=user.id, token=token_value)
    else:
        logger.info("password_reset_token_created", user_id=user.id)

    await _create_audit_log(
        db, user_id=user.id, action="password_reset_requested",
    )

    await send_password_reset_email(user.email, token_value)

    logger.info("password_reset_requested", user_id=user.id)

    return MessageResponse(
        message="If the email exists, a reset link has been sent"
    )


@router.post("/reset-password", response_model=MessageResponse)
async def reset_password(
    body: ResetPasswordRequest,
    request: Request,
    db: AsyncSession = Depends(get_db),
) -> MessageResponse:
    result = await db.execute(
        select(PasswordResetToken).where(PasswordResetToken.token == body.token)
    )
    token_record = result.scalar_one_or_none()

    if not token_record:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Reset token not found",
        )

    if token_record.is_used:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Reset token has already been used",
        )

    if token_record.expires_at.replace(tzinfo=timezone.utc) < datetime.now(timezone.utc):
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Reset token has expired",
        )

    user_result = await db.execute(select(User).where(User.id == token_record.user_id))
    user = user_result.scalar_one_or_none()
    if not user:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="User not found",
        )

    validate_password_strength(body.new_password)

    user.hashed_password = hash_password(body.new_password)
    token_record.is_used = True

    revoke_result = await db.execute(
        select(RefreshToken).where(
            RefreshToken.user_id == user.id,
            RefreshToken.is_revoked.is_(False),
        )
    )
    for rt in revoke_result.scalars().all():
        rt.is_revoked = True

    await db.flush()

    logger.info("password_reset_completed", user_id=user.id)

    await _create_audit_log(
        db, user_id=user.id, action="password_reset_completed", request=request,
    )

    return MessageResponse(message="Password reset successfully")


@router.post("/google", response_model=TokenResponse)
async def google_auth(
    body: GoogleAuthRequest,
    request: Request,
    db: AsyncSession = Depends(get_db),
) -> TokenResponse:
    if settings.ENVIRONMENT == "development":
        google_user_id = f"dev_google_{body.id_token[:16]}"
        email = f"dev_{google_user_id}@gmail.com"
        username = f"google_user_{google_user_id[:8]}"
        full_name = "Dev Google User"
    else:
        raise HTTPException(
            status_code=status.HTTP_501_NOT_IMPLEMENTED,
            detail="Google OAuth verification not configured for production",
        )

    result = await db.execute(select(User).where(User.google_id == google_user_id))
    user = result.scalar_one_or_none()

    if user:
        logger.info("google_login", user_id=user.id, email=user.email)
        await _create_audit_log(
            db, user_id=user.id, action="google_login", request=request,
        )
        return await _create_token_pair(db, user, request)

    existing_email = await db.execute(select(User).where(User.email == email))
    user = existing_email.scalar_one_or_none()

    if user:
        user.google_id = google_user_id
        if not user.is_verified:
            user.is_verified = True
        await db.flush()

        logger.info("google_account_linked", user_id=user.id, email=user.email)
        await _create_audit_log(
            db, user_id=user.id, action="google_account_linked", request=request,
        )
        return await _create_token_pair(db, user, request)

    base_username = username
    counter = 1
    while True:
        check = await db.execute(select(User).where(User.username == username))
        if not check.scalar_one_or_none():
            break
        username = f"{base_username}_{counter}"
        counter += 1

    user = User(
        email=email,
        username=username,
        full_name=full_name,
        is_verified=True,
        google_id=google_user_id,
    )
    db.add(user)
    await db.flush()

    logger.info("google_signup", user_id=user.id, email=user.email)

    await _create_audit_log(
        db, user_id=user.id, action="google_signup", request=request,
    )

    await send_welcome_email(user.email, user.username)

    return await _create_token_pair(db, user, request)
