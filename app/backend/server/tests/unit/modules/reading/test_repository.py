"""阅读模块仓储层测试，使用真实数据库验证所有仓储操作。"""

from datetime import datetime, timezone

import pytest
from sqlalchemy.ext.asyncio import AsyncSession

from app.modules.reading.entity import ReadingProgressEntity
from app.modules.reading.entity_bookmark import BookmarkEntity
from app.modules.reading.entity_stats import ReadingStatsEntity
from app.modules.reading.models import (
    Bookmark,
    BookmarkCreate,
    ReadingProgress,
    ReadingProgressUpsert,
    ReadingStats,
    ReadingStatsUpsert,
)
from app.modules.reading.repository import (
    BookmarkRepository,
    ReadingProgressRepository,
    ReadingStatsRepository,
)
from tests.helpers import make_uuid


# -- 辅助函数 --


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


# -- ReadingProgressRepository 测试 --


class TestReadingProgressRepository:
    """验证 ReadingProgressRepository 的查询、upsert 和分页行为。"""

    async def test_get_by_user_and_book_existing(
        self,
        async_session: AsyncSession,
    ) -> None:
        """应返回匹配的阅读进度记录。"""
        user_id = make_uuid()
        book_id = make_uuid()
        await _insert_progress(
            async_session, user_id=user_id, book_id=book_id, current_chapter=5,
        )

        repo = ReadingProgressRepository(async_session)
        result = await repo.get_by_user_and_book(user_id, book_id)

        assert result is not None
        assert isinstance(result, ReadingProgress)
        assert result.user_id == user_id
        assert result.book_id == book_id
        assert result.current_chapter == 5

    async def test_get_by_user_and_book_nonexistent(
        self,
        async_session: AsyncSession,
    ) -> None:
        """不存在的记录应返回 None。"""
        repo = ReadingProgressRepository(async_session)
        result = await repo.get_by_user_and_book(make_uuid(), make_uuid())
        assert result is None

    async def test_get_by_user_and_book_excludes_deleted(
        self,
        async_session: AsyncSession,
    ) -> None:
        """已软删除的记录应被过滤。"""
        user_id = make_uuid()
        book_id = make_uuid()
        entity = await _insert_progress(
            async_session, user_id=user_id, book_id=book_id,
        )
        entity.deleted_at = datetime.now(timezone.utc)
        await async_session.flush()

        repo = ReadingProgressRepository(async_session)
        result = await repo.get_by_user_and_book(user_id, book_id)
        assert result is None

    async def test_upsert_creates_new_record(
        self,
        async_session: AsyncSession,
    ) -> None:
        """记录不存在时 upsert 应创建新记录。"""
        user_id = make_uuid()
        book_id = make_uuid()
        repo = ReadingProgressRepository(async_session)

        data = ReadingProgressUpsert(current_chapter=1, current_position=0.1)
        result = await repo.upsert(user_id, book_id, data)

        assert isinstance(result, ReadingProgress)
        assert result.user_id == user_id
        assert result.book_id == book_id
        assert result.current_chapter == 1
        assert result.current_position == 0.1
        assert result.last_read_at is not None

    async def test_upsert_updates_existing_record(
        self,
        async_session: AsyncSession,
    ) -> None:
        """记录已存在时 upsert 应更新字段。"""
        user_id = make_uuid()
        book_id = make_uuid()
        await _insert_progress(
            async_session,
            user_id=user_id,
            book_id=book_id,
            current_chapter=1,
            current_position=0.1,
        )

        repo = ReadingProgressRepository(async_session)
        data = ReadingProgressUpsert(current_chapter=3, current_position=0.5)
        result = await repo.upsert(user_id, book_id, data)

        assert result.current_chapter == 3
        assert result.current_position == 0.5

    async def test_upsert_partial_update(
        self,
        async_session: AsyncSession,
    ) -> None:
        """部分更新时未设置的字段应保持不变。"""
        user_id = make_uuid()
        book_id = make_uuid()
        await _insert_progress(
            async_session,
            user_id=user_id,
            book_id=book_id,
            current_chapter=2,
            total_reading_seconds=1000,
        )

        repo = ReadingProgressRepository(async_session)
        data = ReadingProgressUpsert(current_chapter=5)
        result = await repo.upsert(user_id, book_id, data)

        assert result.current_chapter == 5
        assert result.total_reading_seconds == 1000  # 未变

    async def test_upsert_updates_last_read_at(
        self,
        async_session: AsyncSession,
    ) -> None:
        """upsert 应更新 last_read_at 时间戳。"""
        user_id = make_uuid()
        book_id = make_uuid()
        old_time = datetime(2020, 1, 1, tzinfo=timezone.utc)
        await _insert_progress(
            async_session,
            user_id=user_id,
            book_id=book_id,
            last_read_at=old_time,
        )

        repo = ReadingProgressRepository(async_session)
        data = ReadingProgressUpsert(current_chapter=1)
        result = await repo.upsert(user_id, book_id, data)

        assert result.last_read_at > old_time

    async def test_list_recent_returns_items_ordered_by_last_read(
        self,
        async_session: AsyncSession,
    ) -> None:
        """list_recent 应按 last_read_at 降序返回。"""
        user_id = make_uuid()
        t1 = datetime(2024, 1, 1, tzinfo=timezone.utc)
        t2 = datetime(2024, 6, 1, tzinfo=timezone.utc)
        t3 = datetime(2024, 12, 1, tzinfo=timezone.utc)

        await _insert_progress(
            async_session, user_id=user_id, book_id=make_uuid(), last_read_at=t1,
        )
        await _insert_progress(
            async_session, user_id=user_id, book_id=make_uuid(), last_read_at=t3,
        )
        await _insert_progress(
            async_session, user_id=user_id, book_id=make_uuid(), last_read_at=t2,
        )

        repo = ReadingProgressRepository(async_session)
        items, _ = await repo.list_recent(user_id, limit=10)

        assert len(items) == 3
        assert items[0].last_read_at == t3
        assert items[1].last_read_at == t2
        assert items[2].last_read_at == t1

    async def test_list_recent_pagination(
        self,
        async_session: AsyncSession,
    ) -> None:
        """list_recent 应支持游标分页。"""
        user_id = make_uuid()
        for i in range(5):
            await _insert_progress(
                async_session, user_id=user_id, book_id=make_uuid(),
            )

        repo = ReadingProgressRepository(async_session)
        first_page, has_more = await repo.list_recent(user_id, limit=2)

        assert len(first_page) == 2
        assert has_more is True

    async def test_list_recent_filters_by_user(
        self,
        async_session: AsyncSession,
    ) -> None:
        """list_recent 应只返回指定用户的记录。"""
        user_a = make_uuid()
        user_b = make_uuid()
        await _insert_progress(async_session, user_id=user_a, book_id=make_uuid())
        await _insert_progress(async_session, user_id=user_b, book_id=make_uuid())

        repo = ReadingProgressRepository(async_session)
        items, _ = await repo.list_recent(user_a, limit=10)

        assert all(item.user_id == user_a for item in items)


# -- BookmarkRepository 测试 --


class TestBookmarkRepository:
    """验证 BookmarkRepository 的创建、查询和删除行为。"""

    async def test_create_bookmark(self, async_session: AsyncSession) -> None:
        """应成功创建书签并返回领域模型。"""
        user_id = make_uuid()
        book_id = make_uuid()
        repo = BookmarkRepository(async_session)

        data = BookmarkCreate(
            book_id=book_id, chapter_index=3, position=0.5, title="精彩",
        )
        result = await repo.create(data, user_id=user_id)

        assert isinstance(result, Bookmark)
        assert result.user_id == user_id
        assert result.book_id == book_id
        assert result.chapter_index == 3
        assert result.title == "精彩"

    async def test_list_by_book_filters_correctly(
        self,
        async_session: AsyncSession,
    ) -> None:
        """list_by_book 应按 user_id 和 book_id 过滤。"""
        user_id = make_uuid()
        book_a = make_uuid()
        book_b = make_uuid()

        await _insert_bookmark(
            async_session, user_id=user_id, book_id=book_a, title="书A标签",
        )
        await _insert_bookmark(
            async_session, user_id=user_id, book_id=book_b, title="书B标签",
        )
        await _insert_bookmark(
            async_session, user_id=make_uuid(), book_id=book_a, title="他人标签",
        )

        repo = BookmarkRepository(async_session)
        items, _ = await repo.list_by_book(user_id, book_a, limit=10)

        assert len(items) == 1
        assert items[0].title == "书A标签"

    async def test_list_by_book_pagination(
        self,
        async_session: AsyncSession,
    ) -> None:
        """list_by_book 应支持游标分页。"""
        user_id = make_uuid()
        book_id = make_uuid()
        for i in range(5):
            await _insert_bookmark(
                async_session, user_id=user_id, book_id=book_id, title=f"标签{i}",
            )

        repo = BookmarkRepository(async_session)
        first_page, has_more = await repo.list_by_book(
            user_id, book_id, limit=2,
        )

        assert len(first_page) == 2
        assert has_more is True

    async def test_list_by_book_excludes_deleted(
        self,
        async_session: AsyncSession,
    ) -> None:
        """list_by_book 应排除已软删除的记录。"""
        user_id = make_uuid()
        book_id = make_uuid()
        e1 = await _insert_bookmark(
            async_session, user_id=user_id, book_id=book_id, title="活跃",
        )
        e2 = await _insert_bookmark(
            async_session, user_id=user_id, book_id=book_id, title="已删",
        )
        e2.deleted_at = datetime.now(timezone.utc)
        await async_session.flush()

        repo = BookmarkRepository(async_session)
        items, _ = await repo.list_by_book(user_id, book_id, limit=10)

        assert len(items) == 1
        assert items[0].title == "活跃"

    async def test_soft_delete_for_user_success(
        self,
        async_session: AsyncSession,
    ) -> None:
        """soft_delete_for_user 对匹配用户应成功删除。"""
        user_id = make_uuid()
        entity = await _insert_bookmark(
            async_session, user_id=user_id, book_id=make_uuid(),
        )

        repo = BookmarkRepository(async_session)
        result = await repo.soft_delete_for_user(entity.id, user_id)
        assert result is True

        found = await repo.get_by_id(entity.id)
        assert found is None

    async def test_soft_delete_for_user_nonexistent(
        self,
        async_session: AsyncSession,
    ) -> None:
        """soft_delete_for_user 对不存在的实体应返回 False。"""
        repo = BookmarkRepository(async_session)
        result = await repo.soft_delete_for_user(make_uuid(), make_uuid())
        assert result is False


# -- ReadingStatsRepository 测试 --


class TestReadingStatsRepository:
    """验证 ReadingStatsRepository 的查询和 upsert 行为。"""

    async def test_get_by_user_and_book_existing(
        self,
        async_session: AsyncSession,
    ) -> None:
        """应返回匹配的阅读统计记录。"""
        user_id = make_uuid()
        book_id = make_uuid()
        await _insert_stats(
            async_session, user_id=user_id, book_id=book_id, sessions_count=5,
        )

        repo = ReadingStatsRepository(async_session)
        result = await repo.get_by_user_and_book(user_id, book_id)

        assert result is not None
        assert isinstance(result, ReadingStats)
        assert result.sessions_count == 5

    async def test_get_by_user_and_book_nonexistent(
        self,
        async_session: AsyncSession,
    ) -> None:
        """不存在的记录应返回 None。"""
        repo = ReadingStatsRepository(async_session)
        result = await repo.get_by_user_and_book(make_uuid(), make_uuid())
        assert result is None

    async def test_get_by_user_and_book_excludes_deleted(
        self,
        async_session: AsyncSession,
    ) -> None:
        """已软删除的记录应被过滤。"""
        user_id = make_uuid()
        book_id = make_uuid()
        entity = await _insert_stats(
            async_session, user_id=user_id, book_id=book_id,
        )
        entity.deleted_at = datetime.now(timezone.utc)
        await async_session.flush()

        repo = ReadingStatsRepository(async_session)
        result = await repo.get_by_user_and_book(user_id, book_id)
        assert result is None

    async def test_upsert_creates_new_record(
        self,
        async_session: AsyncSession,
    ) -> None:
        """记录不存在时 upsert 应创建新记录。"""
        user_id = make_uuid()
        book_id = make_uuid()
        repo = ReadingStatsRepository(async_session)

        data = ReadingStatsUpsert(sessions_count=1, completion_rate=0.1)
        result = await repo.upsert(user_id, book_id, data)

        assert isinstance(result, ReadingStats)
        assert result.user_id == user_id
        assert result.book_id == book_id
        assert result.sessions_count == 1
        assert result.completion_rate == 0.1

    async def test_upsert_updates_existing_record(
        self,
        async_session: AsyncSession,
    ) -> None:
        """记录已存在时 upsert 应更新字段。"""
        user_id = make_uuid()
        book_id = make_uuid()
        await _insert_stats(
            async_session,
            user_id=user_id,
            book_id=book_id,
            sessions_count=3,
            completion_rate=0.3,
        )

        repo = ReadingStatsRepository(async_session)
        data = ReadingStatsUpsert(sessions_count=10, completion_rate=0.8)
        result = await repo.upsert(user_id, book_id, data)

        assert result.sessions_count == 10
        assert result.completion_rate == 0.8

    async def test_upsert_partial_update(
        self,
        async_session: AsyncSession,
    ) -> None:
        """部分更新时未设置的字段应保持不变。"""
        user_id = make_uuid()
        book_id = make_uuid()
        await _insert_stats(
            async_session,
            user_id=user_id,
            book_id=book_id,
            sessions_count=5,
            average_speed=200,
        )

        repo = ReadingStatsRepository(async_session)
        data = ReadingStatsUpsert(sessions_count=8)
        result = await repo.upsert(user_id, book_id, data)

        assert result.sessions_count == 8
        assert result.average_speed == 200  # 未变
