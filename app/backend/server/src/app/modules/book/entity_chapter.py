"""书籍章节 ORM 实体定义。"""

import uuid

from sqlalchemy import Integer, String
from sqlalchemy.dialects.postgresql import UUID as PG_UUID
from sqlalchemy.orm import Mapped, mapped_column

from app.common.db import Base, TimestampMixin, UUIDMixin


class BookChapterEntity(Base, UUIDMixin, TimestampMixin):
    """书籍章节表实体，存储目录结构与章节元信息。"""

    __tablename__ = "book_chapters"

    book_id: Mapped[uuid.UUID] = mapped_column(
        PG_UUID(as_uuid=True),
        nullable=False,
        index=True,
    )
    parent_id: Mapped[uuid.UUID | None] = mapped_column(
        PG_UUID(as_uuid=True),
        nullable=True,
    )
    chapter_index: Mapped[int] = mapped_column(Integer, nullable=False)
    depth: Mapped[int] = mapped_column(Integer, nullable=False, default=0)
    title: Mapped[str] = mapped_column(String(500), nullable=False)
    word_count: Mapped[int] = mapped_column(Integer, default=0)
    content_ref: Mapped[str | None] = mapped_column(String(1000), nullable=True)
