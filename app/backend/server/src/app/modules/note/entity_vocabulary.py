"""生词本 ORM 实体定义。"""

import uuid
from datetime import datetime

from sqlalchemy import DateTime, Float, Integer, String, Text
from sqlalchemy.dialects.postgresql import UUID as PG_UUID
from sqlalchemy.orm import Mapped, mapped_column

from app.common.db import Base, SoftDeleteMixin, TimestampMixin, UUIDMixin


class VocabularyEntity(Base, UUIDMixin, TimestampMixin, SoftDeleteMixin):
    """生词本表实体，存储用户收集的生词及复习状态。"""

    __tablename__ = "vocabulary"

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
    word: Mapped[str] = mapped_column(String(255), nullable=False)
    context_sentence: Mapped[str | None] = mapped_column(Text, nullable=True)
    chapter_index: Mapped[int | None] = mapped_column(Integer, nullable=True)
    position: Mapped[float | None] = mapped_column(Float, nullable=True)
    definition: Mapped[str | None] = mapped_column(Text, nullable=True)
    phonetic: Mapped[str | None] = mapped_column(String(255), nullable=True)
    part_of_speech: Mapped[str | None] = mapped_column(String(50), nullable=True)
    mastery_level: Mapped[str] = mapped_column(
        String(20),
        nullable=False,
        default="new",
        server_default="new",
    )
    review_count: Mapped[int] = mapped_column(Integer, default=0)
    next_review_at: Mapped[datetime | None] = mapped_column(
        DateTime(timezone=True),
        nullable=True,
    )
