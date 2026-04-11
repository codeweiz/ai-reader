"""阅读模块仓储层：阅读进度、书签、阅读统计的数据持久化。"""

import logging
from datetime import UTC, datetime
from uuid import UUID

from sqlalchemy import select

from app.common.repository import (
    OwnedRepositoryMixin,
    SoftDeleteRepository,
)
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

logger = logging.getLogger(__name__)


class ReadingProgressRepository(
    SoftDeleteRepository[
        ReadingProgressEntity,
        ReadingProgress,
        ReadingProgressUpsert,
        ReadingProgressUpsert,
    ],
    OwnedRepositoryMixin[ReadingProgressEntity, ReadingProgress],
):
    """阅读进度仓储，支持按 (user_id, book_id) 唯一键 upsert。"""

    entity_class = ReadingProgressEntity
    model_class = ReadingProgress

    async def get_by_user_and_book(
        self,
        user_id: UUID,
        book_id: UUID,
    ) -> ReadingProgress | None:
        """按用户 ID 和书籍 ID 查询阅读进度。

        Args:
            user_id: 用户 UUID
            book_id: 书籍 UUID

        Returns:
            阅读进度领域模型，不存在时返回 None
        """
        stmt = self._base_query().where(
            ReadingProgressEntity.user_id == user_id,
            ReadingProgressEntity.book_id == book_id,
        )
        result = await self._session.execute(stmt)
        entity = result.scalar_one_or_none()
        return self._to_model(entity) if entity else None

    async def upsert(
        self,
        user_id: UUID,
        book_id: UUID,
        data: ReadingProgressUpsert,
    ) -> ReadingProgress:
        """按 (user_id, book_id) 进行 upsert 操作。

        存在则更新非 None 字段，不存在则创建新记录。

        Args:
            user_id: 用户 UUID
            book_id: 书籍 UUID
            data: 更新数据

        Returns:
            更新或创建后的阅读进度
        """
        stmt = self._base_query().where(
            ReadingProgressEntity.user_id == user_id,
            ReadingProgressEntity.book_id == book_id,
        )
        result = await self._session.execute(stmt)
        entity = result.scalar_one_or_none()

        now = datetime.now(UTC)

        if entity is not None:
            update_fields = data.model_dump(exclude_unset=True)
            for key, value in update_fields.items():
                setattr(entity, key, value)
            entity.last_read_at = now
            await self._session.flush()
            await self._session.refresh(entity)
            return self._to_model(entity)

        # 不存在时创建新记录
        fields = data.model_dump(exclude_unset=True)
        entity = ReadingProgressEntity(
            user_id=user_id,
            book_id=book_id,
            last_read_at=now,
            **fields,
        )
        self._session.add(entity)
        await self._session.flush()
        return self._to_model(entity)

    async def list_recent(
        self,
        user_id: UUID,
        *,
        before: UUID | None = None,
        limit: int = 20,
    ) -> tuple[list[ReadingProgress], bool]:
        """按最近阅读时间倒序查询用户的阅读进度列表。

        Args:
            user_id: 用户 UUID
            before: 游标 ID
            limit: 每页数量

        Returns:
            (数据列表, 是否还有更多数据)
        """
        stmt = self._owned_query(user_id)

        if before is not None:
            cursor_stmt = select(ReadingProgressEntity.last_read_at).where(
                ReadingProgressEntity.id == before,
            )
            cursor_result = await self._session.execute(cursor_stmt)
            cursor_time = cursor_result.scalar_one_or_none()
            if cursor_time is not None:
                stmt = stmt.where(
                    ReadingProgressEntity.last_read_at < cursor_time,
                )

        stmt = stmt.order_by(ReadingProgressEntity.last_read_at.desc())
        stmt = stmt.limit(limit + 1)
        result = await self._session.execute(stmt)
        entities = list(result.scalars().all())

        has_more = len(entities) > limit
        return self._to_models(entities[:limit]), has_more


class BookmarkRepository(
    SoftDeleteRepository[
        BookmarkEntity,
        Bookmark,
        BookmarkCreate,
        BookmarkCreate,
    ],
    OwnedRepositoryMixin[BookmarkEntity, Bookmark],
):
    """书签仓储，支持按书籍过滤查询。"""

    entity_class = BookmarkEntity
    model_class = Bookmark

    async def list_by_book(
        self,
        user_id: UUID,
        book_id: UUID,
        *,
        before: UUID | None = None,
        limit: int = 20,
    ) -> tuple[list[Bookmark], bool]:
        """按用户和书籍过滤的书签列表查询。

        Args:
            user_id: 用户 UUID
            book_id: 书籍 UUID
            before: 游标 ID
            limit: 每页数量

        Returns:
            (书签列表, 是否还有更多数据)
        """
        stmt = self._owned_query(user_id).where(
            BookmarkEntity.book_id == book_id,
        )

        if before is not None:
            cursor_stmt = select(BookmarkEntity.created_at).where(
                BookmarkEntity.id == before,
            )
            cursor_result = await self._session.execute(cursor_stmt)
            cursor_time = cursor_result.scalar_one_or_none()
            if cursor_time is not None:
                stmt = stmt.where(BookmarkEntity.created_at < cursor_time)

        stmt = stmt.order_by(BookmarkEntity.created_at.desc())
        stmt = stmt.limit(limit + 1)
        result = await self._session.execute(stmt)
        entities = list(result.scalars().all())

        has_more = len(entities) > limit
        return self._to_models(entities[:limit]), has_more


class ReadingStatsRepository(
    SoftDeleteRepository[
        ReadingStatsEntity,
        ReadingStats,
        ReadingStatsUpsert,
        ReadingStatsUpsert,
    ],
    OwnedRepositoryMixin[ReadingStatsEntity, ReadingStats],
):
    """阅读统计仓储，支持按 (user_id, book_id) 唯一键 upsert。"""

    entity_class = ReadingStatsEntity
    model_class = ReadingStats

    async def get_by_user_and_book(
        self,
        user_id: UUID,
        book_id: UUID,
    ) -> ReadingStats | None:
        """按用户 ID 和书籍 ID 查询阅读统计。

        Args:
            user_id: 用户 UUID
            book_id: 书籍 UUID

        Returns:
            阅读统计领域模型，不存在时返回 None
        """
        stmt = self._base_query().where(
            ReadingStatsEntity.user_id == user_id,
            ReadingStatsEntity.book_id == book_id,
        )
        result = await self._session.execute(stmt)
        entity = result.scalar_one_or_none()
        return self._to_model(entity) if entity else None

    async def upsert(
        self,
        user_id: UUID,
        book_id: UUID,
        data: ReadingStatsUpsert,
    ) -> ReadingStats:
        """按 (user_id, book_id) 进行 upsert 操作。

        存在则更新非 None 字段，不存在则创建新记录。

        Args:
            user_id: 用户 UUID
            book_id: 书籍 UUID
            data: 更新数据

        Returns:
            更新或创建后的阅读统计
        """
        stmt = self._base_query().where(
            ReadingStatsEntity.user_id == user_id,
            ReadingStatsEntity.book_id == book_id,
        )
        result = await self._session.execute(stmt)
        entity = result.scalar_one_or_none()

        if entity is not None:
            update_fields = data.model_dump(exclude_unset=True)
            for key, value in update_fields.items():
                setattr(entity, key, value)
            await self._session.flush()
            await self._session.refresh(entity)
            return self._to_model(entity)

        # 不存在时创建新记录
        fields = data.model_dump(exclude_unset=True)
        entity = ReadingStatsEntity(
            user_id=user_id,
            book_id=book_id,
            **fields,
        )
        self._session.add(entity)
        await self._session.flush()
        return self._to_model(entity)
