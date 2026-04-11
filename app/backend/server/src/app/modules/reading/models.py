"""阅读模块领域模型：阅读进度、书签、阅读统计。"""

from datetime import datetime
from uuid import UUID

from app.common.schemas import AppModel


class ReadingProgress(AppModel):
    """阅读进度领域模型，记录用户对某本书的阅读位置和时长。"""

    id: UUID
    user_id: UUID
    book_id: UUID
    current_chapter: int
    current_position: float
    total_reading_seconds: int
    last_read_at: datetime
    created_at: datetime
    updated_at: datetime


class ReadingProgressUpsert(AppModel):
    """阅读进度更新数据，仅包含可修改的字段。

    所有字段可选，仅更新显式设置的字段。
    """

    current_chapter: int | None = None
    current_position: float | None = None
    total_reading_seconds: int | None = None


class Bookmark(AppModel):
    """书签领域模型，记录用户在书籍中标记的位置。"""

    id: UUID
    user_id: UUID
    book_id: UUID
    chapter_index: int | None
    position: float
    title: str | None
    color: str | None
    created_at: datetime
    updated_at: datetime


class BookmarkCreate(AppModel):
    """书签创建数据。"""

    book_id: UUID
    chapter_index: int | None = None
    position: float = 0.0
    title: str | None = None
    color: str | None = None


class ReadingStats(AppModel):
    """阅读统计领域模型，记录阅读时长、速度和完读率。"""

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


class ReadingStatsUpsert(AppModel):
    """阅读统计更新数据，仅包含可修改的字段。"""

    sessions_count: int | None = None
    average_speed: int | None = None
    completion_rate: float | None = None
    started_at: datetime | None = None
    completed_at: datetime | None = None
