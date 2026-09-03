from datetime import datetime
from typing import List, Literal

from pydantic import BaseModel, Field


class VaultItemCreate(BaseModel):
    class Config:
        str_strip_whitespace = True

    title: str = Field(min_length=1, max_length=200)
    category: Literal["chat", "credential", "password", "note"]
    encrypted_payload: str
    cover_image_filename: str | None = None
    stego_metadata: str | None = None


class VaultItemUpdate(BaseModel):
    class Config:
        str_strip_whitespace = True

    title: str | None = None
    category: str | None = None
    encrypted_payload: str | None = None
    is_hidden: bool | None = None


class VaultItemResponse(BaseModel):
    class Config:
        str_strip_whitespace = True
        orm_mode = True

    id: str
    user_id: str
    title: str
    category: str
    encrypted_payload: str
    cover_image_filename: str | None = None
    stego_metadata: str | None = None
    is_hidden: bool = False
    created_at: datetime
    updated_at: datetime


class VaultItemListResponse(BaseModel):
    class Config:
        str_strip_whitespace = True

    items: List[VaultItemResponse]
    total: int
    page: int
    per_page: int
    pages: int = 0
