"""书籍模块服务层，编排书籍导入、查询、更新、删除和章节管理。"""

import logging
from uuid import UUID

from app.common.service import ServiceMixin
from app.core.exceptions import NotFoundError
from app.modules.book.models import Book, BookChapter, BookCreate, BookUpdate
from app.modules.book.repository import BookChapterRepository, BookRepository
from app.modules.book.schemas import BookUpdateRequest, ImportBookRequest

logger = logging.getLogger(__name__)


class BookService(ServiceMixin):
    """书籍服务，提供书籍全生命周期管理和章节查询。"""

    def __init__(
        self,
        book_repo: BookRepository,
        chapter_repo: BookChapterRepository,
    ) -> None:
        self._book_repo = book_repo
        self._chapter_repo = chapter_repo

    async def import_book(self, owner_id: UUID, data: ImportBookRequest) -> Book:
        """导入一本新书。

        Args:
            owner_id: 书籍所有者 UUID
            data: 导入请求数据

        Returns:
            创建后的书籍模型
        """
        create_data = BookCreate(
            title=data.title,
            author=data.author,
            format=data.format,
        )
        book = await self._book_repo.create(create_data, owner_id=owner_id)
        logger.info("书籍导入成功: %s (用户: %s)", book.id, owner_id)
        return book

    async def get_book(self, book_id: UUID, user_id: UUID) -> Book:
        """获取指定书籍详情（验证所有权）。

        Args:
            book_id: 书籍 UUID
            user_id: 当前用户 UUID

        Returns:
            书籍模型

        Raises:
            NotFoundError: 书籍不存在或不属于该用户
        """
        book = await self._book_repo.get_by_id_for_user(book_id, user_id)
        return self._get_or_raise(book, message="书籍不存在")

    async def list_books(
        self,
        user_id: UUID,
        *,
        before: UUID | None = None,
        limit: int = 20,
    ) -> tuple[list[Book], bool]:
        """获取用户的书籍列表（游标分页）。

        Args:
            user_id: 用户 UUID
            before: 游标 ID
            limit: 每页数量

        Returns:
            (书籍列表, 是否还有更多)
        """
        return await self._book_repo.list_for_user(
            user_id,
            before=before,
            limit=limit,
        )

    async def update_book(
        self,
        book_id: UUID,
        user_id: UUID,
        data: BookUpdateRequest,
    ) -> Book:
        """更新书籍信息（验证所有权）。

        Args:
            book_id: 书籍 UUID
            user_id: 当前用户 UUID
            data: 更新请求数据

        Returns:
            更新后的书籍模型

        Raises:
            NotFoundError: 书籍不存在或不属于该用户
        """
        # 先验证所有权
        await self.get_book(book_id, user_id)

        # 仅传递客户端显式设置的字段，避免将未设置字段覆盖为 None
        update_data = BookUpdate.model_validate(
            data.model_dump(exclude_unset=True),
        )
        updated = await self._book_repo.update(book_id, update_data)
        return self._get_or_raise(updated, message="书籍不存在")

    async def delete_book(self, book_id: UUID, user_id: UUID) -> None:
        """软删除书籍（验证所有权）。

        Args:
            book_id: 书籍 UUID
            user_id: 当前用户 UUID

        Raises:
            NotFoundError: 书籍不存在
        """
        deleted = await self._book_repo.soft_delete_for_user(book_id, user_id)
        if not deleted:
            raise NotFoundError("书籍不存在")
        logger.info("书籍已删除: %s (用户: %s)", book_id, user_id)

    async def get_chapters(
        self,
        book_id: UUID,
        user_id: UUID,
    ) -> list[BookChapter]:
        """获取书籍章节列表（验证书籍所有权）。

        Args:
            book_id: 书籍 UUID
            user_id: 当前用户 UUID

        Returns:
            章节列表

        Raises:
            NotFoundError: 书籍不存在或不属于该用户
        """
        # 先验证书籍所有权
        await self.get_book(book_id, user_id)
        return await self._chapter_repo.list_by_book(book_id)

    async def search_books(self, user_id: UUID, query: str) -> list[Book]:
        """按关键词搜索用户的书籍。

        Args:
            user_id: 用户 UUID
            query: 搜索关键词

        Returns:
            匹配的书籍列表
        """
        return await self._book_repo.search_by_title(user_id, query)
