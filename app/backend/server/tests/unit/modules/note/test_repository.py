"""笔记模块仓储层测试，使用真实数据库验证 NoteRepository 和 VocabularyRepository。"""

import uuid
from datetime import datetime, timedelta, timezone

from sqlalchemy.ext.asyncio import AsyncSession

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
from app.modules.note.repository import NoteRepository, VocabularyRepository
from tests.helpers import make_uuid


# -- 辅助函数 --


async def _insert_note(
    session: AsyncSession,
    *,
    user_id: uuid.UUID | None = None,
    book_id: uuid.UUID | None = None,
    content: str = "测试笔记",
    note_type: str = "note",
    **kwargs: object,
) -> NoteEntity:
    """向数据库插入一条测试笔记记录。"""
    entity = NoteEntity(
        id=kwargs.pop("id", make_uuid()),
        user_id=user_id or make_uuid(),
        book_id=book_id or make_uuid(),
        content=content,
        note_type=note_type,
        **kwargs,
    )
    session.add(entity)
    await session.flush()
    return entity


async def _insert_vocabulary(
    session: AsyncSession,
    *,
    user_id: uuid.UUID | None = None,
    book_id: uuid.UUID | None = None,
    word: str = "test",
    **kwargs: object,
) -> VocabularyEntity:
    """向数据库插入一条测试生词记录。"""
    entity = VocabularyEntity(
        id=kwargs.pop("id", make_uuid()),
        user_id=user_id or make_uuid(),
        book_id=book_id or make_uuid(),
        word=word,
        mastery_level=kwargs.pop("mastery_level", "new"),
        review_count=kwargs.pop("review_count", 0),
        **kwargs,
    )
    session.add(entity)
    await session.flush()
    return entity


# -- NoteRepository 测试 --


class TestNoteRepository:
    """验证 NoteRepository 的 CRUD、按书籍过滤和所有权行为。"""

    async def test_create_note_returns_model(
        self, async_session: AsyncSession,
    ) -> None:
        """create 应返回 Note 领域模型。"""
        repo = NoteRepository(async_session)
        user_id = make_uuid()
        data = NoteCreate(
            book_id=make_uuid(),
            content="创建测试笔记",
        )
        result = await repo.create(data, user_id=user_id)

        assert isinstance(result, Note)
        assert result.content == "创建测试笔记"
        assert result.user_id == user_id
        assert result.note_type == "note"

    async def test_get_by_id_for_user_matching(
        self, async_session: AsyncSession,
    ) -> None:
        """get_by_id_for_user 应返回匹配用户的笔记。"""
        user_id = make_uuid()
        entity = await _insert_note(async_session, user_id=user_id)

        repo = NoteRepository(async_session)
        result = await repo.get_by_id_for_user(entity.id, user_id)

        assert result is not None
        assert result.id == entity.id

    async def test_get_by_id_for_user_not_matching(
        self, async_session: AsyncSession,
    ) -> None:
        """get_by_id_for_user 对不匹配的用户应返回 None。"""
        entity = await _insert_note(async_session, user_id=make_uuid())

        repo = NoteRepository(async_session)
        result = await repo.get_by_id_for_user(entity.id, make_uuid())

        assert result is None

    async def test_list_by_book_filters_correctly(
        self, async_session: AsyncSession,
    ) -> None:
        """list_by_book 应仅返回指定书籍的笔记。"""
        user_id = make_uuid()
        book_a = make_uuid()
        book_b = make_uuid()
        await _insert_note(async_session, user_id=user_id, book_id=book_a, content="A的笔记")
        await _insert_note(async_session, user_id=user_id, book_id=book_b, content="B的笔记")

        repo = NoteRepository(async_session)
        items, _ = await repo.list_by_book(user_id, book_a, limit=100)

        assert all(item.book_id == book_a for item in items)
        assert any(item.content == "A的笔记" for item in items)

    async def test_list_by_book_pagination(
        self, async_session: AsyncSession,
    ) -> None:
        """list_by_book 应支持游标分页。"""
        user_id = make_uuid()
        book_id = make_uuid()
        for i in range(4):
            await _insert_note(
                async_session,
                user_id=user_id,
                book_id=book_id,
                content=f"分页笔记{i}",
            )

        repo = NoteRepository(async_session)
        first_page, has_more = await repo.list_by_book(
            user_id, book_id, limit=2,
        )
        assert len(first_page) == 2
        assert has_more is True

        cursor_id = first_page[-1].id
        second_page, _ = await repo.list_by_book(
            user_id, book_id, before=cursor_id, limit=10,
        )
        cursor_created = first_page[-1].created_at
        for item in second_page:
            assert item.created_at < cursor_created

    async def test_list_by_book_excludes_other_users(
        self, async_session: AsyncSession,
    ) -> None:
        """list_by_book 应排除其他用户的笔记。"""
        book_id = make_uuid()
        user_a = make_uuid()
        user_b = make_uuid()
        await _insert_note(async_session, user_id=user_a, book_id=book_id)
        await _insert_note(async_session, user_id=user_b, book_id=book_id)

        repo = NoteRepository(async_session)
        items, _ = await repo.list_by_book(user_a, book_id, limit=100)

        assert all(item.user_id == user_a for item in items)

    async def test_count_by_book(
        self, async_session: AsyncSession,
    ) -> None:
        """count_by_book 应正确统计指定书籍的笔记数。"""
        user_id = make_uuid()
        book_id = make_uuid()
        await _insert_note(async_session, user_id=user_id, book_id=book_id)
        await _insert_note(async_session, user_id=user_id, book_id=book_id)
        await _insert_note(async_session, user_id=user_id, book_id=make_uuid())

        repo = NoteRepository(async_session)
        count = await repo.count_by_book(user_id, book_id)

        assert count == 2

    async def test_soft_delete_excludes_from_list(
        self, async_session: AsyncSession,
    ) -> None:
        """soft_delete 后的笔记不应出现在列表中。"""
        user_id = make_uuid()
        book_id = make_uuid()
        e1 = await _insert_note(async_session, user_id=user_id, book_id=book_id, content="保留")
        e2 = await _insert_note(async_session, user_id=user_id, book_id=book_id, content="删除")

        repo = NoteRepository(async_session)
        await repo.soft_delete(e2.id)

        items, _ = await repo.list_by_book(user_id, book_id, limit=100)
        ids = [item.id for item in items]
        assert e1.id in ids
        assert e2.id not in ids

    async def test_update_note(
        self, async_session: AsyncSession,
    ) -> None:
        """update 应正确更新笔记字段。"""
        user_id = make_uuid()
        entity = await _insert_note(
            async_session, user_id=user_id, content="原始内容",
        )

        repo = NoteRepository(async_session)
        result = await repo.update(entity.id, NoteUpdate(content="更新内容"))

        assert result is not None
        assert result.content == "更新内容"

    async def test_list_for_user_returns_all_books(
        self, async_session: AsyncSession,
    ) -> None:
        """list_for_user 应返回用户跨书籍的所有笔记。"""
        user_id = make_uuid()
        await _insert_note(async_session, user_id=user_id, book_id=make_uuid())
        await _insert_note(async_session, user_id=user_id, book_id=make_uuid())

        repo = NoteRepository(async_session)
        items, _ = await repo.list_for_user(user_id, limit=100)

        assert len(items) >= 2
        assert all(item.user_id == user_id for item in items)


# -- VocabularyRepository 测试 --


class TestVocabularyRepository:
    """验证 VocabularyRepository 的 CRUD、复习查询和所有权行为。"""

    async def test_create_vocabulary_returns_model(
        self, async_session: AsyncSession,
    ) -> None:
        """create 应返回 Vocabulary 领域模型。"""
        repo = VocabularyRepository(async_session)
        user_id = make_uuid()
        data = VocabularyCreate(
            book_id=make_uuid(),
            word="ephemeral",
        )
        result = await repo.create(data, user_id=user_id)

        assert isinstance(result, Vocabulary)
        assert result.word == "ephemeral"
        assert result.user_id == user_id
        assert result.mastery_level == "new"
        assert result.review_count == 0

    async def test_list_due_for_review_includes_null_next_review(
        self, async_session: AsyncSession,
    ) -> None:
        """list_due_for_review 应包含 next_review_at 为 NULL 的生词。"""
        user_id = make_uuid()
        await _insert_vocabulary(
            async_session, user_id=user_id, word="null_review",
            next_review_at=None,
        )

        repo = VocabularyRepository(async_session)
        items = await repo.list_due_for_review(user_id)

        assert any(v.word == "null_review" for v in items)

    async def test_list_due_for_review_includes_past_due(
        self, async_session: AsyncSession,
    ) -> None:
        """list_due_for_review 应包含 next_review_at 已过期的生词。"""
        user_id = make_uuid()
        past = datetime.now(timezone.utc) - timedelta(hours=1)
        await _insert_vocabulary(
            async_session, user_id=user_id, word="past_due",
            next_review_at=past,
        )

        repo = VocabularyRepository(async_session)
        items = await repo.list_due_for_review(user_id)

        assert any(v.word == "past_due" for v in items)

    async def test_list_due_for_review_excludes_future(
        self, async_session: AsyncSession,
    ) -> None:
        """list_due_for_review 应排除 next_review_at 在未来的生词。"""
        user_id = make_uuid()
        future = datetime.now(timezone.utc) + timedelta(days=7)
        await _insert_vocabulary(
            async_session, user_id=user_id, word="future_review",
            next_review_at=future,
        )

        repo = VocabularyRepository(async_session)
        items = await repo.list_due_for_review(user_id)

        assert not any(v.word == "future_review" for v in items)

    async def test_list_due_for_review_respects_limit(
        self, async_session: AsyncSession,
    ) -> None:
        """list_due_for_review 应遵守 limit 限制。"""
        user_id = make_uuid()
        for i in range(5):
            await _insert_vocabulary(
                async_session, user_id=user_id, word=f"review_{i}",
            )

        repo = VocabularyRepository(async_session)
        items = await repo.list_due_for_review(user_id, limit=3)

        assert len(items) <= 3

    async def test_list_due_for_review_excludes_other_users(
        self, async_session: AsyncSession,
    ) -> None:
        """list_due_for_review 应排除其他用户的生词。"""
        user_a = make_uuid()
        user_b = make_uuid()
        await _insert_vocabulary(async_session, user_id=user_a, word="a_word")
        await _insert_vocabulary(async_session, user_id=user_b, word="b_word")

        repo = VocabularyRepository(async_session)
        items = await repo.list_due_for_review(user_a)

        assert all(v.user_id == user_a for v in items)

    async def test_list_by_book_filters_correctly(
        self, async_session: AsyncSession,
    ) -> None:
        """list_by_book 应仅返回指定书籍的生词。"""
        user_id = make_uuid()
        book_a = make_uuid()
        book_b = make_uuid()
        await _insert_vocabulary(async_session, user_id=user_id, book_id=book_a, word="word_a")
        await _insert_vocabulary(async_session, user_id=user_id, book_id=book_b, word="word_b")

        repo = VocabularyRepository(async_session)
        items, _ = await repo.list_by_book(user_id, book_a, limit=100)

        assert all(item.book_id == book_a for item in items)
        assert any(item.word == "word_a" for item in items)

    async def test_list_by_book_pagination(
        self, async_session: AsyncSession,
    ) -> None:
        """list_by_book 应支持游标分页。"""
        user_id = make_uuid()
        book_id = make_uuid()
        for i in range(4):
            await _insert_vocabulary(
                async_session,
                user_id=user_id,
                book_id=book_id,
                word=f"page_word_{i}",
            )

        repo = VocabularyRepository(async_session)
        first_page, has_more = await repo.list_by_book(
            user_id, book_id, limit=2,
        )
        assert len(first_page) == 2
        assert has_more is True

    async def test_update_vocabulary(
        self, async_session: AsyncSession,
    ) -> None:
        """update 应正确更新生词字段。"""
        user_id = make_uuid()
        entity = await _insert_vocabulary(
            async_session, user_id=user_id, word="update_test",
        )

        repo = VocabularyRepository(async_session)
        result = await repo.update(
            entity.id,
            VocabularyUpdate(mastery_level="known", review_count=5),
        )

        assert result is not None
        assert result.mastery_level == "known"
        assert result.review_count == 5

    async def test_soft_delete_excludes_from_list(
        self, async_session: AsyncSession,
    ) -> None:
        """soft_delete 后的生词不应出现在列表中。"""
        user_id = make_uuid()
        e1 = await _insert_vocabulary(async_session, user_id=user_id, word="keep")
        e2 = await _insert_vocabulary(async_session, user_id=user_id, word="remove")

        repo = VocabularyRepository(async_session)
        await repo.soft_delete(e2.id)

        items, _ = await repo.list_for_user(user_id, limit=100)
        words = [item.word for item in items]
        assert "keep" in words
        assert "remove" not in words

    async def test_get_by_id_for_user_matching(
        self, async_session: AsyncSession,
    ) -> None:
        """get_by_id_for_user 应返回匹配用户的生词。"""
        user_id = make_uuid()
        entity = await _insert_vocabulary(async_session, user_id=user_id)

        repo = VocabularyRepository(async_session)
        result = await repo.get_by_id_for_user(entity.id, user_id)

        assert result is not None
        assert result.id == entity.id

    async def test_get_by_id_for_user_not_matching(
        self, async_session: AsyncSession,
    ) -> None:
        """get_by_id_for_user 对不匹配的用户应返回 None。"""
        entity = await _insert_vocabulary(async_session, user_id=make_uuid())

        repo = VocabularyRepository(async_session)
        result = await repo.get_by_id_for_user(entity.id, make_uuid())

        assert result is None
