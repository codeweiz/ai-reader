"""笔记 ORM 实体定义。"""

import uuid

from sqlalchemy import Float, Integer, String, Text
from sqlalchemy.dialects.postgresql import UUID as PG_UUID
from sqlalchemy.orm import Mapped, mapped_column

from app.common.db import Base, SoftDeleteMixin, TimestampMixin, UUIDMixin


class NoteEntity(Base, UUIDMixin, TimestampMixin, SoftDeleteMixin):
    """笔记表实体，存储用户的标注和笔记内容。"""

    __tablename__ = "notes"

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
    chapter_index: Mapped[int | None] = mapped_column(Integer, nullable=True)
    content: Mapped[str] = mapped_column(Text, nullable=False)
    highlight: Mapped[str | None] = mapped_column(Text, nullable=True)
    position_start: Mapped[float | None] = mapped_column(Float, nullable=True)
    position_end: Mapped[float | None] = mapped_column(Float, nullable=True)
    note_type: Mapped[str] = mapped_column(String(20), nullable=False)
    color: Mapped[str | None] = mapped_column(String(20), nullable=True)
