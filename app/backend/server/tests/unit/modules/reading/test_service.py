"""阅读模块服务层测试，使用真实数据库验证所有业务逻辑。"""

from datetime import datetime, timezone

import pytest
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.exceptions import AuthorizationError, NotFoundError
from app.modules.reading.entity import ReadingProgressEntity
from app.modules.reading.entity_bookmark import BookmarkEntity
from app.modules.reading.entity_stats import ReadingStatsEntity
from app.modules.reading.models import (
    Bookmark,
    BookmarkCreate,
    ReadingProgress,
    ReadingProgressUpsert,
    ReadingStats,
)
from app.modules.reading.repository import (
    BookmarkRepository,
    ReadingProgressRepository,
    ReadingStatsRepository,
)
from app.modules.reading.service import ReadingService
from tests.helpers import make_uuid


def _make_service(session: AsyncSession) -> ReadingService:
    """创建带真实仓储的阅读服务实例。"""
    return ReadingService(
        progress_repo=ReadingProgressRepository(session),
        bookmark_repo=BookmarkRepository(session),
        stats_repo=ReadingStatsRepository(session),
    )


async def _insert_progress(
    session: AsyncSession,
    *,
    user_id=None,
    book_id=None,
    **overrides,
) -> ReadingProgressEntity:
    """向数据库插入一条阅读进度测试记录。"""
    entity = ReadingProgressEntity(
        user_id=user_id or make_uuid(),
        book_id=book_id or make_uuid(),
        current_chapter=overrides.get("current_chapter", 0),
        current_position=overrides.get("current_position", 0.0),
        total_reading_seconds=overrides.get("total_reading_seconds", 0),
        last_read_at=overrides.get("last_read_at", datetime.now(timezone.utc)),
    )
    session.add(entity)
    await session.flush()
    return entity


async def _insert_bookmark(
    session: AsyncSession,
    *,
    user_id=None,
    book_id=None,
    **overrides,
) -> BookmarkEntity:
    """向数据库插入一条书签测试记录。"""
    entity = BookmarkEntity(
        user_id=user_id or make_uuid(),
        book_id=book_id or make_uuid(),
        chapter_index=overrides.get("chapter_index"),
        position=overrides.get("position", 0.0),
        title=overrides.get("title"),
        color=overrides.get("color"),
    )
    session.add(entity)
    await session.flush()
    return entity


async def _insert_stats(
    session: AsyncSession,
    *,
    user_id=None,
    book_id=None,
    **overrides,
) -> ReadingStatsEntity:
    """向数据库插入一条阅读统计测试记录。"""
    entity = ReadingStatsEntity(
        user_id=user_id or make_uuid(),
        book_id=book_id or make_uuid(),
        sessions_count=overrides.get("sessions_count", 0),
        average_speed=overrides.get("average_speed", 0),
        completion_rate=overrides.get("completion_rate", 0.0),
        started_at=overrides.get("started_at"),
        completed_at=overrides.get("completed_at"),
    )
    session.add(entity)
    await session.flush()
    return entity


# -- 阅读进度测试 --


class TestUpdateProgress:
    """验证 update_progress 方法行为。"""

    async def test_creates_new_progress(self, async_session: AsyncSession) -> None:
        """不存在进度记录时应自动创建。"""
        service = _make_service(async_session)
        user_id = make_uuid()
        book_id = make_uuid()

        data = ReadingProgressUpsert(current_chapter=1, current_position=0.2)
        result = await service.update_progress(user_id, book_id, data)

        assert isinstance(result, ReadingProgress)
        assert result.current_chapter == 1
        assert result.current_position == 0.2

    async def test_updates_existing_progress(
        self,
        async_session: AsyncSession,
    ) -> None:
        """已存在进度记录时应更新字段。"""
        user_id = make_uuid()
        book_id = make_uuid()
        await _insert_progress(
            async_session, user_id=user_id, book_id=book_id, current_chapter=1,
        )

        service = _make_service(async_session)
        data = ReadingProgressUpsert(current_chapter=5)
        result = await service.update_progress(user_id, book_id, data)

        assert result.current_chapter == 5


class TestGetProgress:
    """验证 get_progress 方法行为。"""

    async def test_returns_existing_progress(
        self,
        async_session: AsyncSession,
    ) -> None:
        """应返回已存在的阅读进度。"""
        user_id = make_uuid()
        book_id = make_uuid()
        await _insert_progress(
            async_session, user_id=user_id, book_id=book_id, current_chapter=3,
        )

        service = _make_service(async_session)
        result = await service.get_progress(user_id, book_id)

        assert result.current_chapter == 3

    async def test_raises_not_found_when_missing(
        self,
        async_session: AsyncSession,
    ) -> None:
        """不存在时应抛出 NotFoundError。"""
        service = _make_service(async_session)
        with pytest.raises(NotFoundError) as exc_info:
            await service.get_progress(make_uuid(), make_uuid())
        assert "阅读进度不存在" in exc_info.value.message


class TestListRecentReads:
    """验证 list_recent_reads 方法行为。"""

    async def test_returns_user_records(self, async_session: AsyncSession) -> None:
        """应返回指定用户的阅读进度列表。"""
        user_id = make_uuid()
        await _insert_progress(async_session, user_id=user_id, book_id=make_uuid())
        await _insert_progress(async_session, user_id=user_id, book_id=make_uuid())
        await _insert_progress(async_session, user_id=make_uuid(), book_id=make_uuid())

        service = _make_service(async_session)
        items, _ = await service.list_recent_reads(user_id, limit=10)

        assert len(items) == 2
        assert all(item.user_id == user_id for item in items)

    async def test_pagination(self, async_session: AsyncSession) -> None:
        """应支持分页。"""
        user_id = make_uuid()
        for _ in range(5):
            await _insert_progress(
                async_session, user_id=user_id, book_id=make_uuid(),
            )

        service = _make_service(async_session)
        items, has_more = await service.list_recent_reads(user_id, limit=2)

        assert len(items) == 2
        assert has_more is True


# -- 书签测试 --


class TestCreateBookmark:
    """验证 create_bookmark 方法行为。"""

    async def test_creates_bookmark(self, async_session: AsyncSession) -> None:
        """应成功创建书签。"""
        user_id = make_uuid()
        book_id = make_uuid()

        service = _make_service(async_session)
        data = BookmarkCreate(
            book_id=book_id, chapter_index=5, position=0.7, title="精彩",
        )
        result = await service.create_bookmark(user_id, data)

        assert isinstance(result, Bookmark)
        assert result.user_id == user_id
        assert result.book_id == book_id
        assert result.chapter_index == 5
        assert result.title == "精彩"


class TestListBookmarks:
    """验证 list_bookmarks 方法行为。"""

    async def test_filters_by_user_and_book(
        self,
        async_session: AsyncSession,
    ) -> None:
        """应按用户和书籍过滤。"""
        user_id = make_uuid()
        book_id = make_uuid()
        await _insert_bookmark(
            async_session, user_id=user_id, book_id=book_id, title="匹配",
        )
        await _insert_bookmark(
            async_session, user_id=user_id, book_id=make_uuid(), title="其他书",
        )
        await _insert_bookmark(
            async_session, user_id=make_uuid(), book_id=book_id, title="他人",
        )

        service = _make_service(async_session)
        items, _ = await service.list_bookmarks(user_id, book_id, limit=10)

        assert len(items) == 1
        assert items[0].title == "匹配"


class TestDeleteBookmark:
    """验证 delete_bookmark 方法行为。"""

    async def test_deletes_own_bookmark(self, async_session: AsyncSession) -> None:
        """应成功软删除自己的书签。"""
        user_id = make_uuid()
        entity = await _insert_bookmark(
            async_session, user_id=user_id, book_id=make_uuid(),
        )

        service = _make_service(async_session)
        await service.delete_bookmark(user_id, entity.id)

        # 验证已被删除
        repo = BookmarkRepository(async_session)
        found = await repo.get_by_id(entity.id)
        assert found is None

    async def test_raises_not_found_for_nonexistent(
        self,
        async_session: AsyncSession,
    ) -> None:
        """不存在的书签应抛出 NotFoundError。"""
        service = _make_service(async_session)
        with pytest.raises(NotFoundError):
            await service.delete_bookmark(make_uuid(), make_uuid())

    async def test_raises_authorization_for_other_user(
        self,
        async_session: AsyncSession,
    ) -> None:
        """删除他人书签应抛出 AuthorizationError。"""
        owner_id = make_uuid()
        entity = await _insert_bookmark(
            async_session, user_id=owner_id, book_id=make_uuid(),
        )

        service = _make_service(async_session)
        with pytest.raises(AuthorizationError):
            await service.delete_bookmark(make_uuid(), entity.id)


# -- 阅读统计测试 --


class TestGetStats:
    """验证 get_stats 方法行为。"""

    async def test_returns_existing_stats(
        self,
        async_session: AsyncSession,
    ) -> None:
        """应返回已存在的阅读统计。"""
        user_id = make_uuid()
        book_id = make_uuid()
        await _insert_stats(
            async_session,
            user_id=user_id,
            book_id=book_id,
            sessions_count=10,
            completion_rate=0.8,
        )

        service = _make_service(async_session)
        result = await service.get_stats(user_id, book_id)

        assert isinstance(result, ReadingStats)
        assert result.sessions_count == 10
        assert result.completion_rate == 0.8

    async def test_raises_not_found_when_missing(
        self,
        async_session: AsyncSession,
    ) -> None:
        """不存在时应抛出 NotFoundError。"""
        service = _make_service(async_session)
        with pytest.raises(NotFoundError) as exc_info:
            await service.get_stats(make_uuid(), make_uuid())
        assert "阅读统计不存在" in exc_info.value.message
