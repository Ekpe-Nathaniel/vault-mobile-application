from pydantic import BaseModel


class MessageResponse(BaseModel):
    class Config:
        str_strip_whitespace = True

    message: str


class HealthResponse(BaseModel):
    class Config:
        str_strip_whitespace = True

    status: str
    version: str
    environment: str
