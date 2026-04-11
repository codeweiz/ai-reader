"""阅读模块领域模型测试。"""

import uuid
from datetime import datetime, timezone

from app.modules.reading.models import (
    Bookmark,
    BookmarkCreate,
    ReadingProgress,
    ReadingProgressUpsert,
    ReadingStats,
    ReadingStatsUpsert,
)
from tests.helpers import make_uuid


class TestReadingProgress:
    """验证 ReadingProgress 领域模型。"""

    def test_from_attributes(self) -> None:
        """应支持 from_attributes 模式转换。"""
        now = datetime.now(timezone.utc)

        class _Fake:
            id = make_uuid()
            user_id = make_uuid()
            book_id = make_uuid()
            current_chapter = 3
            current_position = 0.45
            total_reading_seconds = 3600
            last_read_at = now
            created_at = now
            updated_at = now

        model = ReadingProgress.model_validate(_Fake())
        assert model.current_chapter == 3
        assert model.current_position == 0.45
        assert model.total_reading_seconds == 3600

    def test_all_fields_present(self) -> None:
        """应包含所有预期字段。"""
        now = datetime.now(timezone.utc)
        model = ReadingProgress(
            id=make_uuid(),
            user_id=make_uuid(),
            book_id=make_uuid(),
            current_chapter=1,
            current_position=0.1,
            total_reading_seconds=100,
            last_read_at=now,
            created_at=now,
            updated_at=now,
        )
        assert model.id is not None
        assert model.user_id is not None
        assert model.book_id is not None


class TestReadingProgressUpsert:
    """验证 ReadingProgressUpsert DTO。"""

    def test_all_fields_optional(self) -> None:
        """所有字段应为可选。"""
        data = ReadingProgressUpsert()
        assert data.current_chapter is None
        assert data.current_position is None
        assert data.total_reading_seconds is None

    def test_exclude_unset_only_includes_set_fields(self) -> None:
        """model_dump(exclude_unset=True) 应只包含显式设置的字段。"""
        data = ReadingProgressUpsert(current_chapter=5)
        dumped = data.model_dump(exclude_unset=True)
        assert dumped == {"current_chapter": 5}

    def test_partial_update(self) -> None:
        """部分字段设置时应正确序列化。"""
        data = ReadingProgressUpsert(
            current_chapter=3,
            current_position=0.75,
        )
        dumped = data.model_dump(exclude_unset=True)
        assert "current_chapter" in dumped
        assert "current_position" in dumped
        assert "total_reading_seconds" not in dumped


class TestBookmark:
    """验证 Bookmark 领域模型。"""

    def test_from_attributes(self) -> None:
        """应支持 from_attributes 模式转换。"""
        now = datetime.now(timezone.utc)

        class _Fake:
            id = make_uuid()
            user_id = make_uuid()
            book_id = make_uuid()
            chapter_index = 2
            position = 0.3
            title = "精彩段落"
            color = "#FFD700"
            created_at = now
            updated_at = now

        model = Bookmark.model_validate(_Fake())
        assert model.chapter_index == 2
        assert model.title == "精彩段落"
        assert model.color == "#FFD700"

    def test_nullable_fields(self) -> None:
        """chapter_index、title、color 应允许为 None。"""
        now = datetime.now(timezone.utc)
        model = Bookmark(
            id=make_uuid(),
            user_id=make_uuid(),
            book_id=make_uuid(),
            chapter_index=None,
            position=0.0,
            title=None,
            color=None,
            created_at=now,
            updated_at=now,
        )
        assert model.chapter_index is None
        assert model.title is None
        assert model.color is None


class TestBookmarkCreate:
    """验证 BookmarkCreate DTO。"""

    def test_minimal_creation(self) -> None:
        """仅提供 book_id 应成功创建。"""
        book_id = make_uuid()
        data = BookmarkCreate(book_id=book_id)
        assert data.book_id == book_id
        assert data.chapter_index is None
        assert data.position == 0.0
        assert data.title is None
        assert data.color is None

    def test_full_creation(self) -> None:
        """提供所有字段应成功创建。"""
        book_id = make_uuid()
        data = BookmarkCreate(
            book_id=book_id,
            chapter_index=5,
            position=0.6,
            title="收藏此处",
            color="#FF0000",
        )
        assert data.chapter_index == 5
        assert data.position == 0.6
        assert data.title == "收藏此处"


class TestReadingStats:
    """验证 ReadingStats 领域模型。"""

    def test_from_attributes(self) -> None:
        """应支持 from_attributes 模式转换。"""
        now = datetime.now(timezone.utc)

        class _Fake:
            id = make_uuid()
            user_id = make_uuid()
            book_id = make_uuid()
            sessions_count = 10
            average_speed = 200
            completion_rate = 0.85
            started_at = now
            completed_at = None
            created_at = now
            updated_at = now

        model = ReadingStats.model_validate(_Fake())
        assert model.sessions_count == 10
        assert model.average_speed == 200
        assert model.completion_rate == 0.85
        assert model.completed_at is None

    def test_nullable_datetime_fields(self) -> None:
        """started_at 和 completed_at 应允许为 None。"""
        now = datetime.now(timezone.utc)
        model = ReadingStats(
            id=make_uuid(),
            user_id=make_uuid(),
            book_id=make_uuid(),
            sessions_count=0,
            average_speed=0,
            completion_rate=0.0,
            started_at=None,
            completed_at=None,
            created_at=now,
            updated_at=now,
        )
        assert model.started_at is None
        assert model.completed_at is None


class TestReadingStatsUpsert:
    """验证 ReadingStatsUpsert DTO。"""

    def test_all_fields_optional(self) -> None:
        """所有字段应为可选。"""
        data = ReadingStatsUpsert()
        assert data.sessions_count is None
        assert data.average_speed is None
        assert data.completion_rate is None

    def test_exclude_unset(self) -> None:
        """model_dump(exclude_unset=True) 应只包含显式设置的字段。"""
        data = ReadingStatsUpsert(sessions_count=5)
        dumped = data.model_dump(exclude_unset=True)
        assert dumped == {"sessions_count": 5}
