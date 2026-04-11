"""书籍模块仓储层，提供书籍和章节的数据持久化操作。"""

import logging
from typing import Any
from uuid import UUID

from sqlalchemy import delete

from app.common.repository import BaseRepository, OwnedRepositoryMixin, SoftDeleteRepository
from app.modules.book.entity import BookEntity
from app.modules.book.entity_chapter import BookChapterEntity
from app.modules.book.models import Book, BookChapter, BookCreate, BookUpdate, ChapterCreate

logger = logging.getLogger(__name__)


class BookRepository(
    SoftDeleteRepository[BookEntity, Book, BookCreate, BookUpdate],
    OwnedRepositoryMixin[BookEntity, Book],
):
    """书籍仓储，继承软删除和所有权能力，提供按标题搜索。"""

    entity_class = BookEntity
    model_class = Book
    owner_field = "owner_id"

    async def search_by_title(
        self,
        user_id: UUID,
        query: str,
        *,
        limit: int = 20,
    ) -> list[Book]:
        """按标题或作者模糊搜索用户的书籍。

        Args:
            user_id: 用户 UUID
            query: 搜索关键词
            limit: 返回数量上限

        Returns:
            匹配的书籍列表
        """
        pattern = f"%{query}%"
        stmt = (
            self._owned_query(user_id)
            .where(
                BookEntity.title.ilike(pattern) | BookEntity.author.ilike(pattern),
            )
            .order_by(BookEntity.created_at.desc())
            .limit(limit)
        )
        result = await self._session.execute(stmt)
        entities = list(result.scalars().all())
        return self._to_models(entities)


class BookChapterRepository(
    BaseRepository[BookChapterEntity, BookChapter, ChapterCreate],
):
    """书籍章节仓储，提供按书籍查询、批量创建和按书籍删除。"""

    entity_class = BookChapterEntity
    model_class = BookChapter

    async def list_by_book(self, book_id: UUID) -> list[BookChapter]:
        """按书籍 ID 查询章节列表，按 chapter_index 排序。

        Args:
            book_id: 书籍 UUID

        Returns:
            该书的所有章节列表
        """
        stmt = (
            self._base_query()
            .where(BookChapterEntity.book_id == book_id)
            .order_by(BookChapterEntity.chapter_index.asc())
        )
        result = await self._session.execute(stmt)
        entities = list(result.scalars().all())
        return self._to_models(entities)

    async def bulk_create(self, chapters: list[dict[str, Any]]) -> list[BookChapter]:
        """批量插入章节记录。

        Args:
            chapters: 章节字段字典列表

        Returns:
            创建后的章节模型列表
        """
        entities = [BookChapterEntity(**ch) for ch in chapters]
        self._session.add_all(entities)
        await self._session.flush()
        return self._to_models(entities)

    async def delete_by_book(self, book_id: UUID) -> int:
        """按书籍 ID 删除所有章节。

        Args:
            book_id: 书籍 UUID

        Returns:
            删除的行数
        """
        stmt = delete(BookChapterEntity).where(
            BookChapterEntity.book_id == book_id,
        )
        result = await self._session.execute(stmt)
        return result.rowcount
