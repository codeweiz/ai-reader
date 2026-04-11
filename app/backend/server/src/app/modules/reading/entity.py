"""阅读进度 ORM 实体定义。"""

import uuid
from datetime import datetime

from sqlalchemy import DateTime, Float, Integer, UniqueConstraint
from sqlalchemy.dialects.postgresql import UUID as PG_UUID
from sqlalchemy.orm import Mapped, mapped_column

from app.common.db import Base, SoftDeleteMixin, TimestampMixin, UUIDMixin


class ReadingProgressEntity(Base, UUIDMixin, TimestampMixin, SoftDeleteMixin):
    """阅读进度表实体，记录每本书每个用户的阅读位置。"""

    __tablename__ = "reading_progress"
    __table_args__ = (
        UniqueConstraint("user_id", "book_id", name="uq_reading_progress_user_book"),
    )

    user_id: Mapped[uuid.UUID] = mapped_column(
        PG_UUID(as_uuid=True),
        nullable=False,
        index=True,
    )
    book_id: Mapped[uuid.UUID] = mapped_column(
        PG_UUID(as_uuid=True),
        nullable=False,
        index=True,
    )
    current_chapter: Mapped[int] = mapped_column(Integer, default=0)
    current_position: Mapped[float] = mapped_column(Float, default=0.0)
    total_reading_seconds: Mapped[int] = mapped_column(Integer, default=0)
    last_read_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True),
        nullable=False,
    )
