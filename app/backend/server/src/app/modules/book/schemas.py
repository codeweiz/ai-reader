"""书籍模块请求/响应 DTO。"""

import uuid
from datetime import datetime

from pydantic import BaseModel

from app.common.schemas import AppModel


class ImportBookRequest(BaseModel):
    """书籍导入请求。"""

    title: str
    author: str | None = None
    format: str


class BookUpdateRequest(BaseModel):
    """书籍信息更新请求。"""

    title: str | None = None
    author: str | None = None
    cover_url: str | None = None
    category: str | None = None
    description: str | None = None


class BookResponse(AppModel):
    """书籍完整信息响应。"""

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


class BookSummaryResponse(AppModel):
    """书籍摘要响应，用于列表视图。"""

    id: uuid.UUID
    title: str
    author: str | None
    cover_url: str | None
    format: str
    ai_index_status: str
    created_at: datetime


class BookChapterResponse(AppModel):
    """书籍章节响应。"""

    id: uuid.UUID
    book_id: uuid.UUID
    parent_id: uuid.UUID | None
    chapter_index: int
    depth: int
    title: str
    word_count: int
