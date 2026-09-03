import uuid
from datetime import datetime, timezone

from sqlalchemy import String, ForeignKey
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.core.database import Base


class VaultItem(Base):
    __tablename__ = "vault_items"

    id: Mapped[str] = mapped_column(
        String(32), primary_key=True, default=lambda: uuid.uuid4().hex
    )
    user_id: Mapped[str] = mapped_column(
        String(32), ForeignKey("users.id", ondelete="CASCADE"), nullable=False
    )
    title: Mapped[str] = mapped_column(String(255), nullable=False)
    category: Mapped[str] = mapped_column(
        String(20), nullable=False  # enum: "chat", "credential", "password", "note"
    )
    encrypted_payload: Mapped[str] = mapped_column(
        String(65535), nullable=False  # encrypted data stored as text
    )
    cover_image_filename: Mapped[str | None] = mapped_column(String(255), nullable=True)
    stego_metadata: Mapped[str | None] = mapped_column(
        String(65535), nullable=True  # JSON string with steganography params
    )
    is_hidden: Mapped[bool] = mapped_column(default=False, nullable=False)
    created_at: Mapped[datetime] = mapped_column(
        nullable=False, default=lambda: datetime.now(timezone.utc)
    )
    updated_at: Mapped[datetime] = mapped_column(
        nullable=False, default=lambda: datetime.now(timezone.utc), onupdate=lambda: datetime.now(timezone.utc)
    )

    # Relationships
    user = relationship("User", back_populates="vault_items")
