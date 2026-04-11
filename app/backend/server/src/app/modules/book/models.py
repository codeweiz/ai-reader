"""书籍模块领域模型，定义 Book、BookChapter 及其创建/更新模型。"""

import uuid
from datetime import datetime

from app.common.schemas import AppModel


class Book(AppModel):
    """书籍领域模型，包含完整的元数据和状态字段。"""

    id: uuid.UUID
    title: str
    author: str | None
    cover_url: str | None
    format: str
    language: str | None
    category: str | None
    description: str | None
    publisher: str | None
    isbn: str | None
    published_date: str | None
    total_chapters: int
    file_path: str | None
    file_size: int
    ai_index_status: str
    owner_id: uuid.UUID
    created_at: datetime
    updated_at: datetime
    deleted_at: datetime | None


class BookCreate(AppModel):
    """书籍创建数据，仅包含导入时的必要字段。"""

    title: str
    author: str | None = None
    format: str
    language: str | None = None
    category: str | None = None
    description: str | None = None


class BookUpdate(AppModel):
    """书籍更新数据，所有字段可选（部分更新）。"""

    title: str | None = None
    author: str | None = None
    cover_url: str | None = None
    category: str | None = None
    description: str | None = None


class BookChapter(AppModel):
    """书籍章节领域模型。"""

    id: uuid.UUID
    book_id: uuid.UUID
    parent_id: uuid.UUID | None
    chapter_index: int
    depth: int
    title: str
    word_count: int
    content_ref: str | None
    created_at: datetime
    updated_at: datetime


class ChapterCreate(AppModel):
    """章节创建数据。"""

    book_id: uuid.UUID
    parent_id: uuid.UUID | None = None
    chapter_index: int
    depth: int = 0
    title: str
    word_count: int = 0
    content_ref: str | None = None
