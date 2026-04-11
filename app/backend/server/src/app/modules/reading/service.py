"""阅读模块业务逻辑：阅读进度、书签、阅读统计的编排层。"""

import logging
from uuid import UUID

from app.common.service import ServiceMixin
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

logger = logging.getLogger(__name__)


class ReadingService(ServiceMixin):
    """阅读服务，编排阅读进度、书签和统计的业务逻辑。"""

    def __init__(
        self,
        progress_repo: ReadingProgressRepository,
        bookmark_repo: BookmarkRepository,
        stats_repo: ReadingStatsRepository,
    ) -> None:
        self._progress_repo = progress_repo
        self._bookmark_repo = bookmark_repo
        self._stats_repo = stats_repo

    async def update_progress(
        self,
        user_id: UUID,
        book_id: UUID,
        data: ReadingProgressUpsert,
    ) -> ReadingProgress:
        """更新阅读进度（不存在时自动创建）。

        Args:
            user_id: 用户 UUID
            book_id: 书籍 UUID
            data: 阅读进度更新数据

        Returns:
            更新后的阅读进度
        """
        logger.info("更新阅读进度 user_id=%s book_id=%s", user_id, book_id)
        return await self._progress_repo.upsert(user_id, book_id, data)

    async def get_progress(
        self,
        user_id: UUID,
        book_id: UUID,
    ) -> ReadingProgress:
        """获取指定书籍的阅读进度。

        Args:
            user_id: 用户 UUID
            book_id: 书籍 UUID

        Returns:
            阅读进度领域模型

        Raises:
            NotFoundError: 阅读进度不存在
        """
        progress = await self._progress_repo.get_by_user_and_book(user_id, book_id)
        return self._get_or_raise(progress, message="阅读进度不存在")

    async def list_recent_reads(
        self,
        user_id: UUID,
        *,
        before: UUID | None = None,
        limit: int = 20,
    ) -> tuple[list[ReadingProgress], bool]:
        """获取最近阅读列表（按最后阅读时间倒序）。

        Args:
            user_id: 用户 UUID
            before: 游标 ID
            limit: 每页数量

        Returns:
            (阅读进度列表, 是否还有更多数据)
        """
        return await self._progress_repo.list_recent(
            user_id,
            before=before,
            limit=limit,
        )

    async def create_bookmark(
        self,
        user_id: UUID,
        data: BookmarkCreate,
    ) -> Bookmark:
        """创建书签。

        Args:
            user_id: 用户 UUID
            data: 书签创建数据

        Returns:
            创建后的书签
        """
        logger.info("创建书签 user_id=%s book_id=%s", user_id, data.book_id)
        return await self._bookmark_repo.create(data, user_id=user_id)

    async def list_bookmarks(
        self,
        user_id: UUID,
        book_id: UUID,
        *,
        before: UUID | None = None,
        limit: int = 20,
    ) -> tuple[list[Bookmark], bool]:
        """获取指定书籍的书签列表。

        Args:
            user_id: 用户 UUID
            book_id: 书籍 UUID
            before: 游标 ID
            limit: 每页数量

        Returns:
            (书签列表, 是否还有更多数据)
        """
        return await self._bookmark_repo.list_by_book(
            user_id,
            book_id,
            before=before,
            limit=limit,
        )

    async def delete_bookmark(
        self,
        user_id: UUID,
        bookmark_id: UUID,
    ) -> None:
        """删除书签（软删除，包含所有权校验）。

        Args:
            user_id: 用户 UUID
            bookmark_id: 书签 UUID

        Raises:
            NotFoundError: 书签不存在
            AuthorizationError: 无权操作此书签
        """
        logger.info("删除书签 user_id=%s bookmark_id=%s", user_id, bookmark_id)
        deleted = await self._bookmark_repo.soft_delete_for_user(bookmark_id, user_id)
        if not deleted:
            self._get_or_raise(None, message="书签不存在")

    async def get_stats(
        self,
        user_id: UUID,
        book_id: UUID,
    ) -> ReadingStats:
        """获取指定书籍的阅读统计。

        Args:
            user_id: 用户 UUID
            book_id: 书籍 UUID

        Returns:
            阅读统计领域模型

        Raises:
            NotFoundError: 阅读统计不存在
        """
        stats = await self._stats_repo.get_by_user_and_book(user_id, book_id)
        return self._get_or_raise(stats, message="阅读统计不存在")
