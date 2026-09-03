import math
import os
from uuid import uuid4

from fastapi import (
    APIRouter,
    Depends,
    File,
    Form,
    HTTPException,
    Query,
    Request,
    UploadFile,
    status,
)
from sqlalchemy import func, select, desc
from sqlalchemy.ext.asyncio import AsyncSession
import structlog

from app.core.database import get_db
from app.core.security import CredentialsException, verify_token
from app.core.encryption import (
    VaultEncryptor,
    create_crypto_from_password,
    create_crypto_from_stored,
    VaultCryptoError,
)
from app.core.steganography import (
    StegoEngine, StegoError, ImageValidationError,
    PayloadTooLargeError, PayloadNotFoundError, IntegrityError,
)
from app.models import AuditLog, User, VaultItem
from app.schemas.common import MessageResponse
from app.schemas.vault import (
    VaultItemCreate,
    VaultItemListResponse,
    VaultItemResponse,
    VaultItemUpdate,
)

logger = structlog.get_logger()

router = APIRouter()

MAX_IMAGE_SIZE = 10 * 1024 * 1024  # 10MB
ALLOWED_MIME_TYPES = {"image/png", "image/bmp", "image/tiff"}
ALLOWED_EXTENSIONS = {".png", ".bmp", ".tiff", ".tif"}

stego_engine = StegoEngine(max_image_size_mb=10, max_payload_mb=5)


async def get_current_user(request: Request, db: AsyncSession = Depends(get_db)) -> User:
    auth_header = request.headers.get("Authorization")
    if not auth_header or not auth_header.startswith("Bearer "):
        raise CredentialsException
    token = auth_header.split(" ")[1]
    payload = verify_token(token)
    user_id = payload.get("sub")
    if user_id is None:
        raise CredentialsException
    result = await db.execute(select(User).where(User.id == user_id))
    user = result.scalar_one_or_none()
    if user is None or not user.is_active:
        raise CredentialsException
    return user


def _create_audit_log(
    db: AsyncSession,
    user_id: str,
    action: str,
    resource_type: str | None = None,
    resource_id: str | None = None,
    ip_address: str | None = None,
    user_agent: str | None = None,
) -> AuditLog:
    log = AuditLog(
        id=uuid4().hex,
        user_id=user_id,
        action=action,
        resource_type=resource_type,
        resource_id=resource_id,
        ip_address=ip_address,
        user_agent=user_agent,
    )
    db.add(log)
    return log


def _validate_image_upload(upload: UploadFile) -> None:
    if upload.content_type and upload.content_type not in ALLOWED_MIME_TYPES:
        raise HTTPException(
            status_code=status.HTTP_415_UNSUPPORTED_MEDIA_TYPE,
            detail=f"Unsupported image format: {upload.content_type}. "
                   f"Allowed: PNG, BMP, TIFF",
        )
    if upload.filename:
        ext = os.path.splitext(upload.filename)[1].lower()
        if ext not in ALLOWED_EXTENSIONS:
            raise HTTPException(
                status_code=status.HTTP_415_UNSUPPORTED_MEDIA_TYPE,
                detail=f"Unsupported file extension: {ext}",
            )


async def _read_image_with_size_check(upload: UploadFile) -> bytes:
    image_bytes = await upload.read()
    if len(image_bytes) == 0:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Uploaded file is empty",
        )
    if len(image_bytes) > MAX_IMAGE_SIZE:
        raise HTTPException(
            status_code=status.HTTP_413_REQUEST_ENTITY_TOO_LARGE,
            detail=f"Image too large. Maximum size is {MAX_IMAGE_SIZE // (1024*1024)}MB",
        )
    return image_bytes


def _save_stego_file(user_id: str, image_bytes: bytes) -> str:
    upload_dir = os.path.join("uploads", "stego", user_id)
    os.makedirs(upload_dir, exist_ok=True)
    filename = f"{uuid4().hex}.png"
    file_path = os.path.join(upload_dir, filename)
    with open(file_path, "wb") as f:
        f.write(image_bytes)
    return file_path


@router.post("/", response_model=VaultItemResponse, status_code=status.HTTP_201_CREATED)
async def create_vault_item(
    payload: VaultItemCreate,
    request: Request,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
) -> VaultItemResponse:
    vault_item = VaultItem(
        id=uuid4().hex,
        user_id=current_user.id,
        title=payload.title,
        category=payload.category,
        encrypted_payload=payload.encrypted_payload,
        cover_image_filename=payload.cover_image_filename,
        stego_metadata=payload.stego_metadata,
    )
    db.add(vault_item)
    _create_audit_log(
        db, current_user.id, "vault_item_created",
        resource_type="vault_item",
        ip_address=request.client.host if request.client else None,
        user_agent=request.headers.get("user-agent"),
    )
    await db.commit()
    await db.refresh(vault_item)
    logger.info("vault_item_created", user_id=current_user.id, item_id=vault_item.id)
    return VaultItemResponse.from_orm(vault_item)


@router.get("/", response_model=VaultItemListResponse)
async def list_vault_items(
    page: int = Query(1, ge=1),
    per_page: int = Query(20, ge=1, le=100),
    category: str | None = Query(None),
    search: str | None = Query(None),
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
) -> VaultItemListResponse:
    query = select(VaultItem).where(VaultItem.user_id == current_user.id)
    if category is not None:
        query = query.where(VaultItem.category == category)
    if search is not None:
        query = query.where(VaultItem.title.ilike(f"%{search}%"))
    count_query = select(func.count()).select_from(query.subquery())
    total_result = await db.execute(count_query)
    total = total_result.scalar_one()
    query = query.order_by(desc(VaultItem.created_at))
    query = query.offset((page - 1) * per_page).limit(per_page)
    result = await db.execute(query)
    items = result.scalars().all()
    return VaultItemListResponse(
        items=[VaultItemResponse.from_orm(item) for item in items],
        total=total, page=page, per_page=per_page,
        pages=math.ceil(total / per_page) if total > 0 else 0,
    )


@router.get("/{item_id}", response_model=VaultItemResponse)
async def get_vault_item(
    item_id: str,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
) -> VaultItemResponse:
    result = await db.execute(
        select(VaultItem).where(VaultItem.id == item_id, VaultItem.user_id == current_user.id)
    )
    vault_item = result.scalar_one_or_none()
    if vault_item is None:
        raise HTTPException(status_code=404, detail="Vault item not found")
    return VaultItemResponse.from_orm(vault_item)


@router.put("/{item_id}", response_model=VaultItemResponse)
async def update_vault_item(
    item_id: str,
    payload: VaultItemUpdate,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
) -> VaultItemResponse:
    result = await db.execute(
        select(VaultItem).where(VaultItem.id == item_id, VaultItem.user_id == current_user.id)
    )
    vault_item = result.scalar_one_or_none()
    if vault_item is None:
        raise HTTPException(status_code=404, detail="Vault item not found")
    for field, value in payload.dict(exclude_unset=True).items():
        setattr(vault_item, field, value)
    _create_audit_log(db, current_user.id, "vault_item_updated", resource_type="vault_item", resource_id=vault_item.id)
    await db.commit()
    await db.refresh(vault_item)
    return VaultItemResponse.from_orm(vault_item)


@router.delete("/{item_id}", response_model=MessageResponse)
async def delete_vault_item(
    item_id: str,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
) -> MessageResponse:
    result = await db.execute(
        select(VaultItem).where(VaultItem.id == item_id, VaultItem.user_id == current_user.id)
    )
    vault_item = result.scalar_one_or_none()
    if vault_item is None:
        raise HTTPException(status_code=404, detail="Vault item not found")
    _create_audit_log(db, current_user.id, "vault_item_deleted", resource_type="vault_item", resource_id=vault_item.id)
    await db.delete(vault_item)
    await db.commit()
    return MessageResponse(message="Vault item deleted successfully")


@router.post("/embed", status_code=status.HTTP_201_CREATED, summary="Encrypt and embed secret into image")
async def embed_secret(
    request: Request,
    secret_data: str = Form(..., description="Plaintext secret to encrypt and hide"),
    encryption_key: str = Form(..., description="Passphrase for AES-256-GCM encryption"),
    cover_image: UploadFile = File(..., description="Cover image (PNG, BMP, TIFF, max 10MB)"),
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
) -> dict:
    _validate_image_upload(cover_image)
    image_bytes = await _read_image_with_size_check(cover_image)

    valid, msg = stego_engine.validate_image(image_bytes)
    if not valid:
        raise HTTPException(status_code=400, detail=f"Invalid image: {msg}")

    try:
        encryptor = create_crypto_from_password(encryption_key)
        encrypted_payload = encryptor.encrypt(secret_data)
    except VaultCryptoError as e:
        logger.error("encryption_failed", user_id=current_user.id, error=str(e))
        raise HTTPException(status_code=500, detail="Encryption failed")

    payload_bytes = encrypted_payload.encode("utf-8")
    fits, size_msg = stego_engine.validate_payload_size(image_bytes, len(payload_bytes))
    if not fits:
        raise HTTPException(status_code=400, detail=f"Payload too large for image: {size_msg}")

    try:
        stego_bytes = stego_engine.embed(image_bytes, payload_bytes)
    except StegoError as e:
        logger.error("stego_embed_failed", user_id=current_user.id, error=str(e))
        raise HTTPException(status_code=500, detail=f"Steganography embedding failed: {e}")

    file_path = _save_stego_file(current_user.id, stego_bytes)

    capacity = stego_engine.calculate_capacity(image_bytes)
    _create_audit_log(
        db, current_user.id, "secret_embedded",
        resource_type="stego_image",
        resource_id=os.path.basename(file_path),
        ip_address=request.client.host if request.client else None,
        user_agent=request.headers.get("user-agent"),
    )
    await db.commit()

    logger.info("secret_embedded", user_id=current_user.id, filename=os.path.basename(file_path))
    return {
        "status": "success",
        "filename": os.path.basename(file_path),
        "file_path": file_path,
        "original_filename": cover_image.filename,
        "secret_length": len(secret_data),
        "encrypted_payload_size": len(payload_bytes),
        "image_capacity": capacity,
        "capacity_utilization": f"{(len(payload_bytes) / capacity * 100):.2f}%",
        "encryption_algorithm": "AES-256-GCM",
        "steganography_method": "LSB",
    }


@router.post("/extract", summary="Extract and decrypt hidden data from image")
async def extract_secret(
    request: Request,
    stego_image: UploadFile = File(..., description="Stego image to extract data from"),
    encryption_key: str = Form(..., description="Passphrase for AES-256-GCM decryption"),
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
) -> dict:
    _validate_image_upload(stego_image)
    image_bytes = await _read_image_with_size_check(stego_image)

    try:
        extracted_bytes = stego_engine.extract(image_bytes)
    except PayloadNotFoundError:
        raise HTTPException(status_code=404, detail="No hidden data found in this image")
    except IntegrityError:
        raise HTTPException(status_code=400, detail="Image integrity check failed. The image may have been modified")
    except StegoError as e:
        logger.error("stego_extract_failed", user_id=current_user.id, error=str(e))
        raise HTTPException(status_code=500, detail=f"Extraction failed: {e}")

    encrypted_payload = extracted_bytes.decode("utf-8", errors="strict")

    try:
        salt = VaultEncryptor.unpack(encrypted_payload)[0]
        decryptor = create_crypto_from_stored(salt, encryption_key)
        plaintext = decryptor.decrypt(encrypted_payload)
    except VaultCryptoError:
        _create_audit_log(
            db, current_user.id, "extraction_decrypt_failed",
            resource_type="stego_image",
            ip_address=request.client.host if request.client else None,
        )
        await db.commit()
        raise HTTPException(status_code=400, detail="Decryption failed. Wrong key or corrupted payload")

    _create_audit_log(
        db, current_user.id, "secret_extracted",
        resource_type="stego_image",
        resource_id=stego_image.filename or "unknown",
        ip_address=request.client.host if request.client else None,
        user_agent=request.headers.get("user-agent"),
    )
    await db.commit()

    logger.info("secret_extracted", user_id=current_user.id)
    return {
        "status": "success",
        "secret_data": plaintext,
        "data_length": len(plaintext),
        "source_filename": stego_image.filename,
        "decryption_algorithm": "AES-256-GCM",
        "steganography_method": "LSB",
    }


@router.post("/capacity", summary="Check image capacity for steganography")
async def check_capacity(
    cover_image: UploadFile = File(...),
    current_user: User = Depends(get_current_user),
) -> dict:
    image_bytes = await _read_image_with_size_check(cover_image)
    valid, msg = stego_engine.validate_image(image_bytes)
    if not valid:
        raise HTTPException(status_code=400, detail=f"Invalid image: {msg}")
    capacity = stego_engine.calculate_capacity(image_bytes)
    return {
        "max_payload_bytes": capacity,
        "max_payload_kb": round(capacity / 1024, 2),
        "max_secret_text_chars": round(capacity * 0.75),
        "message": f"This image can hold approximately {capacity // 1024}KB of hidden data",
    }
