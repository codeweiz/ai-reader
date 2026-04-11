"""书籍模块仓储层测试，验证 BookRepository 和 BookChapterRepository 的数据操作。"""

from uuid import uuid4

import pytest
from sqlalchemy.ext.asyncio import AsyncSession

from app.modules.book.models import BookCreate, BookUpdate, ChapterCreate
from app.modules.book.repository import BookChapterRepository, BookRepository


class TestBookRepository:
    """验证 BookRepository 的 CRUD、软删除、所有权过滤和搜索。"""

    async def test_create_book(self, async_session: AsyncSession) -> None:
        """创建书籍应返回完整的领域模型。"""
        repo = BookRepository(async_session)
        owner_id = uuid4()
        data = BookCreate(title="测试书籍", format="epub")
        book = await repo.create(data, owner_id=owner_id)

        assert book.title == "测试书籍"
        assert book.format == "epub"
        assert book.owner_id == owner_id
        assert book.ai_index_status == "pending"
        assert book.deleted_at is None

    async def test_get_by_id(self, async_session: AsyncSession) -> None:
        """按 ID 查询应返回对应书籍。"""
        repo = BookRepository(async_session)
        owner_id = uuid4()
        data = BookCreate(title="可查书", format="pdf")
        created = await repo.create(data, owner_id=owner_id)

        found = await repo.get_by_id(created.id)
        assert found is not None
        assert found.id == created.id
        assert found.title == "可查书"

    async def test_get_by_id_nonexistent(self, async_session: AsyncSession) -> None:
        """查询不存在的 ID 应返回 None。"""
        repo = BookRepository(async_session)
        result = await repo.get_by_id(uuid4())
        assert result is None

    async def test_get_by_id_for_user(self, async_session: AsyncSession) -> None:
        """按 ID 和用户查询应仅返回属于该用户的书籍。"""
        repo = BookRepository(async_session)
        owner_id = uuid4()
        other_id = uuid4()
        data = BookCreate(title="我的书", format="epub")
        created = await repo.create(data, owner_id=owner_id)

        # 所有者能查到
        found = await repo.get_by_id_for_user(created.id, owner_id)
        assert found is not None
        assert found.id == created.id

        # 非所有者查不到
        not_found = await repo.get_by_id_for_user(created.id, other_id)
        assert not_found is None

    async def test_list_for_user(self, async_session: AsyncSession) -> None:
        """按用户列表查询应仅返回该用户的书籍。"""
        repo = BookRepository(async_session)
        user_a = uuid4()
        user_b = uuid4()

        await repo.create(BookCreate(title="A 的书1", format="epub"), owner_id=user_a)
        await repo.create(BookCreate(title="A 的书2", format="pdf"), owner_id=user_a)
        await repo.create(BookCreate(title="B 的书", format="mobi"), owner_id=user_b)

        books_a, has_more_a = await repo.list_for_user(user_a)
        assert len(books_a) == 2
        assert all(b.owner_id == user_a for b in books_a)
        assert not has_more_a

        books_b, _ = await repo.list_for_user(user_b)
        assert len(books_b) == 1

    async def test_list_for_user_has_more_flag(
        self,
        async_session: AsyncSession,
    ) -> None:
        """limit 小于总数时 has_more 应为 True。"""
        repo = BookRepository(async_session)
        user_id = uuid4()

        for i in range(3):
            await repo.create(
                BookCreate(title=f"分页书{i}", format="epub"),
                owner_id=user_id,
            )

        # limit 小于总数
        page, has_more = await repo.list_for_user(user_id, limit=2)
        assert len(page) == 2
        assert has_more is True

        # limit 大于等于总数
        all_books, no_more = await repo.list_for_user(user_id, limit=10)
        assert len(all_books) == 3
        assert no_more is False

    async def test_update_book(self, async_session: AsyncSession) -> None:
        """更新书籍应仅修改指定字段。"""
        repo = BookRepository(async_session)
        owner_id = uuid4()
        data = BookCreate(title="原标题", author="原作者", format="epub")
        created = await repo.create(data, owner_id=owner_id)

        update_data = BookUpdate(title="新标题")
        updated = await repo.update(created.id, update_data)
        assert updated is not None
        assert updated.title == "新标题"
        assert updated.author == "原作者"  # 未更新的字段保持不变

    async def test_soft_delete(self, async_session: AsyncSession) -> None:
        """软删除后，常规查询应查不到该书籍。"""
        repo = BookRepository(async_session)
        owner_id = uuid4()
        data = BookCreate(title="待删除", format="epub")
        created = await repo.create(data, owner_id=owner_id)

        result = await repo.soft_delete(created.id)
        assert result is True

        # 常规查询查不到
        found = await repo.get_by_id(created.id)
        assert found is None

        # 包含已删除的查询能查到
        found_deleted = await repo.get_by_id_including_deleted(created.id)
        assert found_deleted is not None
        assert found_deleted.deleted_at is not None

    async def test_soft_delete_for_user(self, async_session: AsyncSession) -> None:
        """所有权验证软删除：非所有者应抛出 AuthorizationError。"""
        from app.core.exceptions import AuthorizationError

        repo = BookRepository(async_session)
        owner_id = uuid4()
        other_id = uuid4()
        data = BookCreate(title="他人之书", format="epub")
        created = await repo.create(data, owner_id=owner_id)

        with pytest.raises(AuthorizationError):
            await repo.soft_delete_for_user(created.id, other_id)

        # 所有者可以删除
        result = await repo.soft_delete_for_user(created.id, owner_id)
        assert result is True

    async def test_soft_delete_nonexistent(self, async_session: AsyncSession) -> None:
        """软删除不存在的书籍应返回 False。"""
        repo = BookRepository(async_session)
        result = await repo.soft_delete(uuid4())
        assert result is False

    async def test_search_by_title(self, async_session: AsyncSession) -> None:
        """按标题模糊搜索应返回匹配的书籍。"""
        repo = BookRepository(async_session)
        user_id = uuid4()

        await repo.create(
            BookCreate(title="Python 编程", author="Guido", format="epub"),
            owner_id=user_id,
        )
        await repo.create(
            BookCreate(title="Java 入门", author="James", format="pdf"),
            owner_id=user_id,
        )
        await repo.create(
            BookCreate(title="数据分析", author="Python 爱好者", format="mobi"),
            owner_id=user_id,
        )

        # 按标题搜索
        results = await repo.search_by_title(user_id, "Python")
        assert len(results) == 2  # 标题含 Python + 作者含 Python

        # 不匹配的搜索
        results_none = await repo.search_by_title(user_id, "Ruby")
        assert len(results_none) == 0

    async def test_search_does_not_cross_users(
        self,
        async_session: AsyncSession,
    ) -> None:
        """搜索应仅返回当前用户的书籍。"""
        repo = BookRepository(async_session)
        user_a = uuid4()
        user_b = uuid4()

        await repo.create(
            BookCreate(title="共享书名", format="epub"),
            owner_id=user_a,
        )
        await repo.create(
            BookCreate(title="共享书名", format="pdf"),
            owner_id=user_b,
        )

        results = await repo.search_by_title(user_a, "共享")
        assert len(results) == 1
        assert results[0].owner_id == user_a

    async def test_search_excludes_soft_deleted(
        self,
        async_session: AsyncSession,
    ) -> None:
        """搜索应排除已软删除的书籍。"""
        repo = BookRepository(async_session)
        user_id = uuid4()

        book = await repo.create(
            BookCreate(title="将被删除的书", format="epub"),
            owner_id=user_id,
        )
        await repo.soft_delete(book.id)

        results = await repo.search_by_title(user_id, "将被删除")
        assert len(results) == 0

    async def test_exists(self, async_session: AsyncSession) -> None:
        """exists 应正确判断书籍是否存在。"""
        repo = BookRepository(async_session)
        owner_id = uuid4()
        data = BookCreate(title="存在的书", format="epub")
        created = await repo.create(data, owner_id=owner_id)

        assert await repo.exists(created.id) is True
        assert await repo.exists(uuid4()) is False


class TestBookChapterRepository:
    """验证 BookChapterRepository 的章节操作。"""

    async def test_create_chapter(self, async_session: AsyncSession) -> None:
        """创建章节应返回完整的章节模型。"""
        repo = BookChapterRepository(async_session)
        book_id = uuid4()
        data = ChapterCreate(
            book_id=book_id,
            chapter_index=0,
            title="第一章",
        )
        chapter = await repo.create(data)

        assert chapter.book_id == book_id
        assert chapter.title == "第一章"
        assert chapter.chapter_index == 0
        assert chapter.depth == 0

    async def test_list_by_book(self, async_session: AsyncSession) -> None:
        """按书籍查询章节应按 chapter_index 排序返回。"""
        repo = BookChapterRepository(async_session)
        book_id = uuid4()

        # 乱序创建
        await repo.create(ChapterCreate(
            book_id=book_id, chapter_index=2, title="第三章",
        ))
        await repo.create(ChapterCreate(
            book_id=book_id, chapter_index=0, title="第一章",
        ))
        await repo.create(ChapterCreate(
            book_id=book_id, chapter_index=1, title="第二章",
        ))

        chapters = await repo.list_by_book(book_id)
        assert len(chapters) == 3
        assert [c.chapter_index for c in chapters] == [0, 1, 2]
        assert [c.title for c in chapters] == ["第一章", "第二章", "第三章"]

    async def test_list_by_book_empty(self, async_session: AsyncSession) -> None:
        """查询没有章节的书籍应返回空列表。"""
        repo = BookChapterRepository(async_session)
        chapters = await repo.list_by_book(uuid4())
        assert chapters == []

    async def test_list_by_book_isolates_books(
        self,
        async_session: AsyncSession,
    ) -> None:
        """查询应只返回指定书籍的章节。"""
        repo = BookChapterRepository(async_session)
        book_a = uuid4()
        book_b = uuid4()

        await repo.create(ChapterCreate(
            book_id=book_a, chapter_index=0, title="A 的章节",
        ))
        await repo.create(ChapterCreate(
            book_id=book_b, chapter_index=0, title="B 的章节",
        ))

        chapters = await repo.list_by_book(book_a)
        assert len(chapters) == 1
        assert chapters[0].title == "A 的章节"

    async def test_bulk_create(self, async_session: AsyncSession) -> None:
        """批量创建章节应一次插入多条记录。"""
        repo = BookChapterRepository(async_session)
        book_id = uuid4()
        chapter_dicts = [
            {"book_id": book_id, "chapter_index": 0, "title": "序章", "depth": 0},
            {"book_id": book_id, "chapter_index": 1, "title": "第一章", "depth": 0},
            {"book_id": book_id, "chapter_index": 2, "title": "第二章", "depth": 0},
        ]

        created = await repo.bulk_create(chapter_dicts)
        assert len(created) == 3
        assert created[0].title == "序章"
        assert created[2].title == "第二章"

        # 验证实际写入
        all_chapters = await repo.list_by_book(book_id)
        assert len(all_chapters) == 3

    async def test_delete_by_book(self, async_session: AsyncSession) -> None:
        """按书籍删除章节应删除该书的所有章节并返回删除数量。"""
        repo = BookChapterRepository(async_session)
        book_id = uuid4()
        other_book_id = uuid4()

        await repo.bulk_create([
            {"book_id": book_id, "chapter_index": 0, "title": "章节1"},
            {"book_id": book_id, "chapter_index": 1, "title": "章节2"},
            {"book_id": other_book_id, "chapter_index": 0, "title": "其他书章节"},
        ])

        deleted_count = await repo.delete_by_book(book_id)
        assert deleted_count == 2

        # 该书的章节应已清空
        remaining = await repo.list_by_book(book_id)
        assert len(remaining) == 0

        # 其他书的章节不受影响
        other_remaining = await repo.list_by_book(other_book_id)
        assert len(other_remaining) == 1

    async def test_delete_by_book_empty(self, async_session: AsyncSession) -> None:
        """删除没有章节的书籍应返回 0。"""
        repo = BookChapterRepository(async_session)
        deleted_count = await repo.delete_by_book(uuid4())
        assert deleted_count == 0
