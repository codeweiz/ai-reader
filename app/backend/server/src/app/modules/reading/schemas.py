"""阅读模块请求/响应 DTO 定义。"""

from datetime import datetime
from uuid import UUID

from pydantic import BaseModel

from app.common.schemas import AppModel


class UpdateProgressRequest(BaseModel):
    """更新阅读进度请求体。"""

    current_chapter: int | None = None
    current_position: float | None = None
    total_reading_seconds: int | None = None


class ReadingProgressResponse(AppModel):
    """阅读进度响应。"""

    id: UUID
    user_id: UUID
    book_id: UUID
    current_chapter: int
    current_position: float
    total_reading_seconds: int
    last_read_at: datetime
    created_at: datetime
    updated_at: datetime


class CreateBookmarkRequest(BaseModel):
    """创建书签请求体。"""

    book_id: UUID
    chapter_index: int | None = None
    position: float = 0.0
    title: str | None = None
    color: str | None = None


class BookmarkResponse(AppModel):
    """书签响应。"""

    id: UUID
    user_id: UUID
    book_id: UUID
    chapter_index: int | None
    position: float
    title: str | None
    color: str | None
    created_at: datetime
    updated_at: datetime


class ReadingStatsResponse(AppModel):
    """阅读统计响应。"""

    id: UUID
    user_id: UUID
    book_id: UUID
    sessions_count: int
    average_speed: int
    completion_rate: float
    started_at: datetime | None
    completed_at: datetime | None
    created_at: datetime
    updated_at: datetime
