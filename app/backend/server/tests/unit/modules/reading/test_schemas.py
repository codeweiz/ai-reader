"""阅读模块 schemas 测试，验证请求/响应 DTO 的序列化和校验。"""

from datetime import datetime, timezone

import pytest
from pydantic import ValidationError

from app.modules.reading.schemas import (
    BookmarkResponse,
    CreateBookmarkRequest,
    ReadingProgressResponse,
    ReadingStatsResponse,
    UpdateProgressRequest,
)
from tests.helpers import make_uuid


class TestUpdateProgressRequest:
    """验证 UpdateProgressRequest 的校验行为。"""

    def test_all_fields_optional(self) -> None:
        """所有字段应为可选。"""
        req = UpdateProgressRequest()
        assert req.current_chapter is None
        assert req.current_position is None
        assert req.total_reading_seconds is None

    def test_partial_fields(self) -> None:
        """部分字段设置应成功。"""
        req = UpdateProgressRequest(current_chapter=5)
        assert req.current_chapter == 5
        assert req.current_position is None

    def test_exclude_unset(self) -> None:
        """exclude_unset 应只包含显式设置的字段。"""
        req = UpdateProgressRequest(current_chapter=3, current_position=0.5)
        dumped = req.model_dump(exclude_unset=True)
        assert "current_chapter" in dumped
        assert "current_position" in dumped
        assert "total_reading_seconds" not in dumped


class TestReadingProgressResponse:
    """验证 ReadingProgressResponse 的序列化行为。"""

    def test_from_attributes(self) -> None:
        """应支持 from_attributes 模式转换。"""
        now = datetime.now(timezone.utc)

        class _Fake:
            id = make_uuid()
            user_id = make_uuid()
            book_id = make_uuid()
            current_chapter = 5
            current_position = 0.8
            total_reading_seconds = 7200
            last_read_at = now
            created_at = now
            updated_at = now

        resp = ReadingProgressResponse.model_validate(_Fake())
        assert resp.current_chapter == 5
        assert resp.total_reading_seconds == 7200


class TestCreateBookmarkRequest:
    """验证 CreateBookmarkRequest 的校验行为。"""

    def test_minimal_creation(self) -> None:
        """仅提供 book_id 应成功。"""
        book_id = make_uuid()
        req = CreateBookmarkRequest(book_id=book_id)
        assert req.book_id == book_id
        assert req.chapter_index is None
        assert req.position == 0.0

    def test_full_creation(self) -> None:
        """提供所有字段应成功。"""
        req = CreateBookmarkRequest(
            book_id=make_uuid(),
            chapter_index=3,
            position=0.5,
            title="精彩",
            color="#FF0000",
        )
        assert req.chapter_index == 3
        assert req.title == "精彩"

    def test_requires_book_id(self) -> None:
        """缺少 book_id 应抛出 ValidationError。"""
        with pytest.raises(ValidationError):
            CreateBookmarkRequest()


class TestBookmarkResponse:
    """验证 BookmarkResponse 的序列化行为。"""

    def test_from_attributes(self) -> None:
        """应支持 from_attributes 模式转换。"""
        now = datetime.now(timezone.utc)

        class _Fake:
            id = make_uuid()
            user_id = make_uuid()
            book_id = make_uuid()
            chapter_index = 2
            position = 0.3
            title = "好段落"
            color = "#00FF00"
            created_at = now
            updated_at = now

        resp = BookmarkResponse.model_validate(_Fake())
        assert resp.title == "好段落"
        assert resp.color == "#00FF00"


class TestReadingStatsResponse:
    """验证 ReadingStatsResponse 的序列化行为。"""

    def test_from_attributes(self) -> None:
        """应支持 from_attributes 模式转换。"""
        now = datetime.now(timezone.utc)

        class _Fake:
            id = make_uuid()
            user_id = make_uuid()
            book_id = make_uuid()
            sessions_count = 20
            average_speed = 300
            completion_rate = 1.0
            started_at = now
            completed_at = now
            created_at = now
            updated_at = now

        resp = ReadingStatsResponse.model_validate(_Fake())
        assert resp.sessions_count == 20
        assert resp.completion_rate == 1.0
        assert resp.completed_at is not None

    def test_nullable_datetime_fields(self) -> None:
        """started_at 和 completed_at 应允许为 None。"""
        now = datetime.now(timezone.utc)

        class _Fake:
            id = make_uuid()
            user_id = make_uuid()
            book_id = make_uuid()
            sessions_count = 0
            average_speed = 0
            completion_rate = 0.0
            started_at = None
            completed_at = None
            created_at = now
            updated_at = now

        resp = ReadingStatsResponse.model_validate(_Fake())
        assert resp.started_at is None
        assert resp.completed_at is None
