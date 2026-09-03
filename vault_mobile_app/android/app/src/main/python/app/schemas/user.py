from datetime import datetime

from pydantic import BaseModel


class UserResponse(BaseModel):
    class Config:
        str_strip_whitespace = True
        orm_mode = True

    id: str
    email: str
    username: str
    full_name: str | None = None
    is_verified: bool = False
    avatar_url: str | None = None
    created_at: datetime


class UserProfileUpdate(BaseModel):
    class Config:
        str_strip_whitespace = True

    full_name: str | None = None
    username: str | None = None
    avatar_url: str | None = None


class ChangePasswordRequest(BaseModel):
    class Config:
        str_strip_whitespace = True

    current_password: str
    new_password: str
