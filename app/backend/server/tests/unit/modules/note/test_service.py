"""笔记模块服务层测试，使用真实数据库验证 NoteService 的业务逻辑。"""

import uuid

import pytest
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.exceptions import AuthorizationError, NotFoundError
from app.modules.note.entity import NoteEntity
from app.modules.note.entity_vocabulary import VocabularyEntity
from app.modules.note.models import (
    NoteCreate,
    NoteUpdate,
    VocabularyCreate,
    VocabularyUpdate,
)
from app.modules.note.repository import NoteRepository, VocabularyRepository
from app.modules.note.service import NoteService
from tests.helpers import make_uuid


# -- 辅助函数 --


def _make_service(session: AsyncSession) -> NoteService:
    """创建 NoteService 实例。"""
    note_repo = NoteRepository(session)
    vocab_repo = VocabularyRepository(session)
    return NoteService(note_repo, vocab_repo)


async def _insert_note(
    session: AsyncSession,
    *,
    user_id: uuid.UUID,
    book_id: uuid.UUID | None = None,
    content: str = "测试笔记",
) -> NoteEntity:
    """直接向数据库插入笔记实体。"""
    entity = NoteEntity(
        id=make_uuid(),
        user_id=user_id,
        book_id=book_id or make_uuid(),
        content=content,
        note_type="note",
    )
    session.add(entity)
    await session.flush()
    return entity


async def _insert_vocabulary(
    session: AsyncSession,
    *,
    user_id: uuid.UUID,
    book_id: uuid.UUID | None = None,
    word: str = "test",
) -> VocabularyEntity:
    """直接向数据库插入生词实体。"""
    entity = VocabularyEntity(
        id=make_uuid(),
        user_id=user_id,
        book_id=book_id or make_uuid(),
        word=word,
        mastery_level="new",
        review_count=0,
    )
    session.add(entity)
    await session.flush()
    return entity


# -- 笔记服务测试 --


class TestNoteServiceNote:
    """验证 NoteService 的笔记相关业务逻辑。"""

    async def test_create_note(self, async_session: AsyncSession) -> None:
        """create_note 应创建并返回笔记。"""
        service = _make_service(async_session)
        user_id = make_uuid()
        data = NoteCreate(book_id=make_uuid(), content="新笔记")

        result = await service.create_note(user_id, data)

        assert result.content == "新笔记"
        assert result.user_id == user_id

    async def test_get_note_existing(self, async_session: AsyncSession) -> None:
        """get_note 应返回存在的笔记。"""
        user_id = make_uuid()
        entity = await _insert_note(async_session, user_id=user_id)
        service = _make_service(async_session)

        result = await service.get_note(user_id, entity.id)

        assert result.id == entity.id
        assert result.content == "测试笔记"

    async def test_get_note_not_found_raises(
        self, async_session: AsyncSession,
    ) -> None:
        """get_note 查询不存在的笔记应抛出 NotFoundError。"""
        service = _make_service(async_session)
        with pytest.raises(NotFoundError):
            await service.get_note(make_uuid(), make_uuid())

    async def test_get_note_wrong_user_raises(
        self, async_session: AsyncSession,
    ) -> None:
        """get_note 查询其他用户的笔记应抛出 NotFoundError。"""
        entity = await _insert_note(async_session, user_id=make_uuid())
        service = _make_service(async_session)

        with pytest.raises(NotFoundError):
            await service.get_note(make_uuid(), entity.id)

    async def test_list_notes_by_book(self, async_session: AsyncSession) -> None:
        """list_notes 应返回指定书籍的笔记。"""
        user_id = make_uuid()
        book_id = make_uuid()
        await _insert_note(async_session, user_id=user_id, book_id=book_id)
        await _insert_note(async_session, user_id=user_id, book_id=book_id)
        await _insert_note(async_session, user_id=user_id, book_id=make_uuid())

        service = _make_service(async_session)
        items, _ = await service.list_notes(user_id, book_id, limit=100)

        assert len(items) == 2
        assert all(item.book_id == book_id for item in items)

    async def test_list_all_notes(self, async_session: AsyncSession) -> None:
        """list_all_notes 应返回用户的所有笔记。"""
        user_id = make_uuid()
        await _insert_note(async_session, user_id=user_id, book_id=make_uuid())
        await _insert_note(async_session, user_id=user_id, book_id=make_uuid())

        service = _make_service(async_session)
        items, _ = await service.list_all_notes(user_id, limit=100)

        assert len(items) >= 2
        assert all(item.user_id == user_id for item in items)

    async def test_update_note(self, async_session: AsyncSession) -> None:
        """update_note 应更新笔记内容。"""
        user_id = make_uuid()
        entity = await _insert_note(
            async_session, user_id=user_id, content="原内容",
        )

        service = _make_service(async_session)
        result = await service.update_note(
            user_id, entity.id, NoteUpdate(content="新内容"),
        )

        assert result.content == "新内容"

    async def test_update_note_not_found_raises(
        self, async_session: AsyncSession,
    ) -> None:
        """update_note 更新不存在的笔记应抛出 NotFoundError。"""
        service = _make_service(async_session)
        with pytest.raises(NotFoundError):
            await service.update_note(
                make_uuid(), make_uuid(), NoteUpdate(content="无效"),
            )

    async def test_update_note_wrong_user_raises(
        self, async_session: AsyncSession,
    ) -> None:
        """update_note 更新其他用户的笔记应抛出 NotFoundError。"""
        entity = await _insert_note(async_session, user_id=make_uuid())
        service = _make_service(async_session)

        with pytest.raises(NotFoundError):
            await service.update_note(
                make_uuid(), entity.id, NoteUpdate(content="无权"),
            )

    async def test_delete_note(self, async_session: AsyncSession) -> None:
        """delete_note 应软删除笔记。"""
        user_id = make_uuid()
        entity = await _insert_note(async_session, user_id=user_id)

        service = _make_service(async_session)
        await service.delete_note(user_id, entity.id)

        # 删除后 get_note 应抛出 NotFoundError
        with pytest.raises(NotFoundError):
            await service.get_note(user_id, entity.id)

    async def test_delete_note_not_found_raises(
        self, async_session: AsyncSession,
    ) -> None:
        """delete_note 删除不存在的笔记应抛出 NotFoundError。"""
        service = _make_service(async_session)
        with pytest.raises(NotFoundError):
            await service.delete_note(make_uuid(), make_uuid())

    async def test_delete_note_wrong_user_raises(
        self, async_session: AsyncSession,
    ) -> None:
        """delete_note 删除其他用户的笔记应抛出 AuthorizationError。"""
        entity = await _insert_note(async_session, user_id=make_uuid())
        service = _make_service(async_session)

        with pytest.raises(AuthorizationError):
            await service.delete_note(make_uuid(), entity.id)


# -- 生词服务测试 --


class TestNoteServiceVocabulary:
    """验证 NoteService 的生词相关业务逻辑。"""

    async def test_add_vocabulary(self, async_session: AsyncSession) -> None:
        """add_vocabulary 应创建并返回生词。"""
        service = _make_service(async_session)
        user_id = make_uuid()
        data = VocabularyCreate(book_id=make_uuid(), word="serendipity")

        result = await service.add_vocabulary(user_id, data)

        assert result.word == "serendipity"
        assert result.user_id == user_id
        assert result.mastery_level == "new"

    async def test_list_vocabulary(self, async_session: AsyncSession) -> None:
        """list_vocabulary 应返回用户的生词列表。"""
        user_id = make_uuid()
        await _insert_vocabulary(async_session, user_id=user_id, word="word1")
        await _insert_vocabulary(async_session, user_id=user_id, word="word2")

        service = _make_service(async_session)
        items, _ = await service.list_vocabulary(user_id, limit=100)

        assert len(items) >= 2
        assert all(item.user_id == user_id for item in items)

    async def test_list_vocabulary_for_review(
        self, async_session: AsyncSession,
    ) -> None:
        """list_vocabulary_for_review 应返回待复习的生词。"""
        user_id = make_uuid()
        await _insert_vocabulary(
            async_session, user_id=user_id, word="review_word",
        )

        service = _make_service(async_session)
        items = await service.list_vocabulary_for_review(user_id)

        assert any(v.word == "review_word" for v in items)

    async def test_update_vocabulary(self, async_session: AsyncSession) -> None:
        """update_vocabulary 应更新生词信息。"""
        user_id = make_uuid()
        entity = await _insert_vocabulary(
            async_session, user_id=user_id, word="update_me",
        )

        service = _make_service(async_session)
        result = await service.update_vocabulary(
            user_id,
            entity.id,
            VocabularyUpdate(mastery_level="familiar"),
        )

        assert result.mastery_level == "familiar"

    async def test_update_vocabulary_not_found_raises(
        self, async_session: AsyncSession,
    ) -> None:
        """update_vocabulary 更新不存在的生词应抛出 NotFoundError。"""
        service = _make_service(async_session)
        with pytest.raises(NotFoundError):
            await service.update_vocabulary(
                make_uuid(), make_uuid(),
                VocabularyUpdate(mastery_level="known"),
            )

    async def test_update_vocabulary_wrong_user_raises(
        self, async_session: AsyncSession,
    ) -> None:
        """update_vocabulary 更新其他用户的生词应抛出 NotFoundError。"""
        entity = await _insert_vocabulary(
            async_session, user_id=make_uuid(),
        )
        service = _make_service(async_session)

        with pytest.raises(NotFoundError):
            await service.update_vocabulary(
                make_uuid(), entity.id,
                VocabularyUpdate(definition="无权修改"),
            )

    async def test_delete_vocabulary(self, async_session: AsyncSession) -> None:
        """delete_vocabulary 应软删除生词。"""
        user_id = make_uuid()
        entity = await _insert_vocabulary(
            async_session, user_id=user_id, word="to_delete",
        )

        service = _make_service(async_session)
        await service.delete_vocabulary(user_id, entity.id)

        # 删除后应不在列表中
        items, _ = await service.list_vocabulary(user_id, limit=100)
        assert not any(v.word == "to_delete" for v in items)

    async def test_delete_vocabulary_not_found_raises(
        self, async_session: AsyncSession,
    ) -> None:
        """delete_vocabulary 删除不存在的生词应抛出 NotFoundError。"""
        service = _make_service(async_session)
        with pytest.raises(NotFoundError):
            await service.delete_vocabulary(make_uuid(), make_uuid())

    async def test_delete_vocabulary_wrong_user_raises(
        self, async_session: AsyncSession,
    ) -> None:
        """delete_vocabulary 删除其他用户的生词应抛出 AuthorizationError。"""
        entity = await _insert_vocabulary(
            async_session, user_id=make_uuid(),
        )
        service = _make_service(async_session)

        with pytest.raises(AuthorizationError):
            await service.delete_vocabulary(make_uuid(), entity.id)
