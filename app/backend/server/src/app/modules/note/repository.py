"""笔记模块仓储层，提供笔记和生词的数据持久化操作。"""

import logging
from datetime import UTC, datetime
from uuid import UUID

from sqlalchemy import func, select

from app.common.repository import OwnedRepositoryMixin, SoftDeleteRepository
from app.modules.note.entity import NoteEntity
from app.modules.note.entity_vocabulary import VocabularyEntity
from app.modules.note.models import (
    Note,
    NoteCreate,
    NoteUpdate,
    Vocabulary,
    VocabularyCreate,
    VocabularyUpdate,
)

logger = logging.getLogger(__name__)


class NoteRepository(
    SoftDeleteRepository[NoteEntity, Note, NoteCreate, NoteUpdate],
    OwnedRepositoryMixin[NoteEntity, Note],
):
    """笔记仓储，支持软删除和所有权过滤。"""

    entity_class = NoteEntity
    model_class = Note

    async def list_by_book(
        self,
        user_id: UUID,
        book_id: UUID,
        *,
        before: UUID | None = None,
        limit: int = 20,
    ) -> tuple[list[Note], bool]:
        """按用户和书籍查询笔记列表（游标分页）。

        Args:
            user_id: 用户 UUID
            book_id: 书籍 UUID
            before: 游标 ID
            limit: 每页数量

        Returns:
            (笔记列表, 是否还有更多)
        """
        stmt = self._owned_query(user_id).where(
            self.entity_class.book_id == book_id,
        )

        if before is not None:
            cursor_stmt = select(self.entity_class.created_at).where(
                self.entity_class.id == before,
            )
            result = await self._session.execute(cursor_stmt)
            cursor_created_at = result.scalar_one_or_none()
            if cursor_created_at is not None:
                stmt = stmt.where(
                    self.entity_class.created_at < cursor_created_at,
                )

        stmt = stmt.order_by(self.entity_class.created_at.desc())
        stmt = stmt.limit(limit + 1)

        result = await self._session.execute(stmt)
        entities = list(result.scalars().all())

        has_more = len(entities) > limit
        return self._to_models(entities[:limit]), has_more

    async def count_by_book(self, user_id: UUID, book_id: UUID) -> int:
        """统计某本书的笔记数。

        Args:
            user_id: 用户 UUID
            book_id: 书籍 UUID

        Returns:
            笔记数量
        """
        stmt = (
            select(func.count())
            .select_from(self.entity_class)
            .where(
                self.entity_class.deleted_at.is_(None),
                self.entity_class.user_id == user_id,
                self.entity_class.book_id == book_id,
            )
        )
        result = await self._session.execute(stmt)
        return result.scalar_one()


class VocabularyRepository(
    SoftDeleteRepository[VocabularyEntity, Vocabulary, VocabularyCreate, VocabularyUpdate],
    OwnedRepositoryMixin[VocabularyEntity, Vocabulary],
):
    """生词仓储，支持软删除、所有权过滤和复习查询。"""

    entity_class = VocabularyEntity
    model_class = Vocabulary

    async def list_due_for_review(
        self,
        user_id: UUID,
        *,
        limit: int = 20,
    ) -> list[Vocabulary]:
        """查询待复习的生词。

        条件：next_review_at <= 当前时间 或 next_review_at 为 NULL。
        按 next_review_at 升序排列（NULL 优先）。

        Args:
            user_id: 用户 UUID
            limit: 最大返回数量

        Returns:
            待复习的生词列表
        """
        now = datetime.now(UTC)
        stmt = (
            self._owned_query(user_id)
            .where(
                (self.entity_class.next_review_at <= now)
                | (self.entity_class.next_review_at.is_(None)),
            )
            .order_by(self.entity_class.next_review_at.asc().nulls_first())
            .limit(limit)
        )
        result = await self._session.execute(stmt)
        entities = list(result.scalars().all())
        return self._to_models(entities)

    async def list_by_book(
        self,
        user_id: UUID,
        book_id: UUID,
        *,
        before: UUID | None = None,
        limit: int = 20,
    ) -> tuple[list[Vocabulary], bool]:
        """按用户和书籍查询生词列表（游标分页）。

        Args:
            user_id: 用户 UUID
            book_id: 书籍 UUID
            before: 游标 ID
            limit: 每页数量

        Returns:
            (生词列表, 是否还有更多)
        """
        stmt = self._owned_query(user_id).where(
            self.entity_class.book_id == book_id,
        )

        if before is not None:
            cursor_stmt = select(self.entity_class.created_at).where(
                self.entity_class.id == before,
            )
            result = await self._session.execute(cursor_stmt)
            cursor_created_at = result.scalar_one_or_none()
            if cursor_created_at is not None:
                stmt = stmt.where(
                    self.entity_class.created_at < cursor_created_at,
                )

        stmt = stmt.order_by(self.entity_class.created_at.desc())
        stmt = stmt.limit(limit + 1)

        result = await self._session.execute(stmt)
        entities = list(result.scalars().all())

        has_more = len(entities) > limit
        return self._to_models(entities[:limit]), has_more
