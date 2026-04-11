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


class UserUpdateRequest(BaseModel):
    """用户信息更新请求。"""

    nickname: str | None = None
    avatar_url: str | None = None


class UserProfileResponse(BaseModel):
    """用户画像响应。"""

    id: uuid.UUID
    user_id: uuid.UUID
    reading_preference: str | None
    cognitive_level: str | None
    english_level: str | None
    interests: str | None
    personality_traits: str | None
    ai_summary: str | None
    created_at: datetime
    updated_at: datetime

    model_config = {"from_attributes": True}


class UserProfileUpdateRequest(BaseModel):
    """用户画像更新请求。"""

    reading_preference: str | None = None
    cognitive_level: str | None = None
    english_level: str | None = None
    interests: str | None = None
