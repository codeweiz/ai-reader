"""用户模块请求/响应 DTO。"""

import uuid
from datetime import datetime

from pydantic import BaseModel, EmailStr


class UserCreateRequest(BaseModel):
    """用户注册请求。"""

    email: EmailStr
    password: str
    nickname: str | None = None


class UserResponse(BaseModel):
    """用户信息响应。"""

    id: uuid.UUID
    email: str
    nickname: str | None
    avatar_url: str | None
    subscription_tier: str
    created_at: datetime
    updated_at: datetime

    model_config = {"from_attributes": True}


class UserLoginRequest(BaseModel):
    """用户登录请求。"""

    email: EmailStr
    password: str


class TokenResponse(BaseModel):
    """登录令牌响应。"""

    access_token: str
    token_type: str = "bearer"
