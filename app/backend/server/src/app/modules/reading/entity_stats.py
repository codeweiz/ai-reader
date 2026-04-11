"""阅读统计 ORM 实体定义。"""

import uuid
from datetime import datetime

from sqlalchemy import DateTime, Float, Integer, UniqueConstraint
from sqlalchemy.dialects.postgresql import UUID as PG_UUID
from sqlalchemy.orm import Mapped, mapped_column

from app.common.db import Base, SoftDeleteMixin, TimestampMixin, UUIDMixin


class ReadingStatsEntity(Base, UUIDMixin, TimestampMixin, SoftDeleteMixin):
    """阅读统计表实体，记录阅读时长、速度和完读率。"""

    __tablename__ = "reading_stats"
    __table_args__ = (
        UniqueConstraint("user_id", "book_id", name="uq_reading_stats_user_book"),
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
    sessions_count: Mapped[int] = mapped_column(Integer, default=0)
    average_speed: Mapped[int] = mapped_column(Integer, default=0)
    completion_rate: Mapped[float] = mapped_column(Float, default=0.0)
    started_at: Mapped[datetime | None] = mapped_column(
        DateTime(timezone=True),
        nullable=True,
    )
    completed_at: Mapped[datetime | None] = mapped_column(
        DateTime(timezone=True),
        nullable=True,
    )
