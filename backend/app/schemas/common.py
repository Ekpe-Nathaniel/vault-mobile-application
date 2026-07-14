from pydantic import BaseModel, ConfigDict


class MessageResponse(BaseModel):
    model_config = ConfigDict(str_strip_whitespace=True)

    message: str


class HealthResponse(BaseModel):
    model_config = ConfigDict(str_strip_whitespace=True)

    status: str
    version: str
    environment: str
