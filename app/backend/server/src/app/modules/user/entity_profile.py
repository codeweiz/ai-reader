"""用户画像 ORM 实体定义。"""

import uuid

from sqlalchemy import String, Text
from sqlalchemy.dialects.postgresql import UUID as PG_UUID
from sqlalchemy.orm import Mapped, mapped_column

from app.common.db import Base, TimestampMixin, UUIDMixin


class UserProfileEntity(Base, UUIDMixin, TimestampMixin):
    """用户画像表实体，存储 AI 分析的阅读偏好与认知水平。"""

    __tablename__ = "user_profiles"

    user_id: Mapped[uuid.UUID] = mapped_column(
        PG_UUID(as_uuid=True),
        unique=True,
        nullable=False,
        index=True,
    )
    reading_preference: Mapped[str | None] = mapped_column(Text, nullable=True)
    cognitive_level: Mapped[str | None] = mapped_column(String(20), nullable=True)
    english_level: Mapped[str | None] = mapped_column(String(20), nullable=True)
    interests: Mapped[str | None] = mapped_column(Text, nullable=True)
    personality_traits: Mapped[str | None] = mapped_column(Text, nullable=True)
    ai_summary: Mapped[str | None] = mapped_column(Text, nullable=True)
