"""用户模块领域模型，定义 User、UserProfile 及其创建/更新模型。"""

import uuid
from datetime import datetime

from pydantic import EmailStr

from app.common.schemas import AppModel


class User(AppModel):
    """用户领域模型（脱敏版，不含密码）。"""

    id: uuid.UUID
    email: str
    nickname: str | None
    avatar_url: str | None
    created_at: datetime
    updated_at: datetime


class UserWithPassword(AppModel):
    """含密码哈希的用户模型，仅供登录验证等内部场景使用。"""

    id: uuid.UUID
    email: str
    hashed_password: str
    nickname: str | None
    avatar_url: str | None
    created_at: datetime
    updated_at: datetime


class UserCreate(AppModel):
    """用户创建数据。"""

    email: EmailStr
    password: str
    nickname: str | None = None


class UserUpdate(AppModel):
    """用户信息更新数据。"""

    nickname: str | None = None
    avatar_url: str | None = None


class UserProfile(AppModel):
    """用户画像领域模型。"""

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


class UserProfileUpdate(AppModel):
    """用户画像更新数据。"""

    reading_preference: str | None = None
    cognitive_level: str | None = None
    english_level: str | None = None
    interests: str | None = None
