"""笔记模块服务层，编排笔记和生词的业务逻辑。"""

import logging
from uuid import UUID

from app.common.service import ServiceMixin
from app.modules.note.models import (
    Note,
    NoteCreate,
    NoteUpdate,
    Vocabulary,
    VocabularyCreate,
    VocabularyUpdate,
)
from app.modules.note.repository import NoteRepository, VocabularyRepository

logger = logging.getLogger(__name__)


class NoteService(ServiceMixin):
    """笔记服务，提供笔记 CRUD 和生词管理能力。"""

    def __init__(
        self,
        note_repo: NoteRepository,
        vocab_repo: VocabularyRepository,
    ) -> None:
        self._note_repo = note_repo
        self._vocab_repo = vocab_repo

    # -- 笔记操作 --

    async def create_note(self, user_id: UUID, data: NoteCreate) -> Note:
        """创建笔记。

        Args:
            user_id: 当前用户 UUID
            data: 笔记创建数据

        Returns:
            创建成功的笔记
        """
        note = await self._note_repo.create(data, user_id=user_id)
        logger.info("笔记创建成功: user=%s, note=%s", user_id, note.id)
        return note

    async def get_note(self, user_id: UUID, note_id: UUID) -> Note:
        """获取笔记详情。

        Args:
            user_id: 当前用户 UUID
            note_id: 笔记 UUID

        Returns:
            笔记详情

        Raises:
            NotFoundError: 笔记不存在或不属于当前用户
        """
        note = self._get_or_raise(
            await self._note_repo.get_by_id_for_user(note_id, user_id),
            message="笔记不存在",
        )
        return note

    async def list_notes(
        self,
        user_id: UUID,
        book_id: UUID,
        *,
        before: UUID | None = None,
        limit: int = 20,
    ) -> tuple[list[Note], bool]:
        """按书籍查询笔记列表。

        Args:
            user_id: 当前用户 UUID
            book_id: 书籍 UUID
            before: 游标 ID
            limit: 每页数量

        Returns:
            (笔记列表, 是否还有更多)
        """
        return await self._note_repo.list_by_book(
            user_id,
            book_id,
            before=before,
            limit=limit,
        )

    async def list_all_notes(
        self,
        user_id: UUID,
        *,
        before: UUID | None = None,
        limit: int = 20,
    ) -> tuple[list[Note], bool]:
        """查询用户全部笔记列表（跨书籍）。

        Args:
            user_id: 当前用户 UUID
            before: 游标 ID
            limit: 每页数量

        Returns:
            (笔记列表, 是否还有更多)
        """
        return await self._note_repo.list_for_user(
            user_id,
            before=before,
            limit=limit,
        )

    async def update_note(
        self,
        user_id: UUID,
        note_id: UUID,
        data: NoteUpdate,
    ) -> Note:
        """更新笔记内容或颜色。

        Args:
            user_id: 当前用户 UUID
            note_id: 笔记 UUID
            data: 更新数据

        Returns:
            更新后的笔记

        Raises:
            NotFoundError: 笔记不存在或不属于当前用户
        """
        # 先验证所有权
        self._get_or_raise(
            await self._note_repo.get_by_id_for_user(note_id, user_id),
            message="笔记不存在",
        )
        updated = self._get_or_raise(
            await self._note_repo.update(note_id, data),
            message="笔记不存在",
        )
        logger.info("笔记更新成功: user=%s, note=%s", user_id, note_id)
        return updated

    async def delete_note(self, user_id: UUID, note_id: UUID) -> None:
        """删除笔记（软删除）。

        Args:
            user_id: 当前用户 UUID
            note_id: 笔记 UUID

        Raises:
            NotFoundError: 笔记不存在
            AuthorizationError: 笔记不属于当前用户
        """
        deleted = await self._note_repo.soft_delete_for_user(note_id, user_id)
        if not deleted:
            from app.core.exceptions import NotFoundError

            raise NotFoundError("笔记不存在")
        logger.info("笔记删除成功: user=%s, note=%s", user_id, note_id)

    # -- 生词操作 --

    async def add_vocabulary(
        self,
        user_id: UUID,
        data: VocabularyCreate,
    ) -> Vocabulary:
        """添加生词到生词本。

        Args:
            user_id: 当前用户 UUID
            data: 生词创建数据

        Returns:
            创建成功的生词
        """
        vocab = await self._vocab_repo.create(data, user_id=user_id)
        logger.info("生词添加成功: user=%s, word=%s", user_id, data.word)
        return vocab

    async def list_vocabulary(
        self,
        user_id: UUID,
        *,
        before: UUID | None = None,
        limit: int = 20,
    ) -> tuple[list[Vocabulary], bool]:
        """查询用户全部生词列表。

        Args:
            user_id: 当前用户 UUID
            before: 游标 ID
            limit: 每页数量

        Returns:
            (生词列表, 是否还有更多)
        """
        return await self._vocab_repo.list_for_user(
            user_id,
            before=before,
            limit=limit,
        )

    async def list_vocabulary_for_review(
        self,
        user_id: UUID,
        *,
        limit: int = 20,
    ) -> list[Vocabulary]:
        """查询待复习的生词。

        Args:
            user_id: 当前用户 UUID
            limit: 最大返回数量

        Returns:
            待复习的生词列表
        """
        return await self._vocab_repo.list_due_for_review(
            user_id,
            limit=limit,
        )

    async def update_vocabulary(
        self,
        user_id: UUID,
        vocab_id: UUID,
        data: VocabularyUpdate,
    ) -> Vocabulary:
        """更新生词信息（释义、掌握程度等）。

        Args:
            user_id: 当前用户 UUID
            vocab_id: 生词 UUID
            data: 更新数据

        Returns:
            更新后的生词

        Raises:
            NotFoundError: 生词不存在或不属于当前用户
        """
        self._get_or_raise(
            await self._vocab_repo.get_by_id_for_user(vocab_id, user_id),
            message="生词不存在",
        )
        updated = self._get_or_raise(
            await self._vocab_repo.update(vocab_id, data),
            message="生词不存在",
        )
        logger.info("生词更新成功: user=%s, vocab=%s", user_id, vocab_id)
        return updated

    async def delete_vocabulary(
        self,
        user_id: UUID,
        vocab_id: UUID,
    ) -> None:
        """删除生词（软删除）。

        Args:
            user_id: 当前用户 UUID
            vocab_id: 生词 UUID

        Raises:
            NotFoundError: 生词不存在
            AuthorizationError: 生词不属于当前用户
        """
        deleted = await self._vocab_repo.soft_delete_for_user(vocab_id, user_id)
        if not deleted:
            from app.core.exceptions import NotFoundError

            raise NotFoundError("生词不存在")
        logger.info("生词删除成功: user=%s, vocab=%s", user_id, vocab_id)
