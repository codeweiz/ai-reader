"""书籍模块服务层测试，验证 BookService 的业务逻辑编排。"""

from uuid import uuid4

import pytest
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.exceptions import AuthorizationError, NotFoundError
from app.modules.book.repository import BookChapterRepository, BookRepository
from app.modules.book.schemas import BookUpdateRequest, ImportBookRequest
from app.modules.book.service import BookService


def _make_service(session: AsyncSession) -> BookService:
    """创建 BookService 实例。"""
    return BookService(BookRepository(session), BookChapterRepository(session))


class TestImportBook:
    """验证书籍导入。"""

    async def test_import_book_returns_book(
        self,
        async_session: AsyncSession,
    ) -> None:
        """导入书籍应返回创建后的 Book 模型。"""
        service = _make_service(async_session)
        owner_id = uuid4()
        req = ImportBookRequest(title="新书", format="epub")

        book = await service.import_book(owner_id, req)

        assert book.title == "新书"
        assert book.format == "epub"
        assert book.owner_id == owner_id
        assert book.ai_index_status == "pending"

    async def test_import_book_with_author(
        self,
        async_session: AsyncSession,
    ) -> None:
        """导入时传入作者应正确记录。"""
        service = _make_service(async_session)
        owner_id = uuid4()
        req = ImportBookRequest(title="带作者的书", author="张三", format="pdf")

        book = await service.import_book(owner_id, req)
        assert book.author == "张三"


class TestGetBook:
    """验证获取书籍详情。"""

    async def test_get_existing_book(
        self,
        async_session: AsyncSession,
    ) -> None:
        """获取存在的书籍应返回正确数据。"""
        service = _make_service(async_session)
        owner_id = uuid4()
        created = await service.import_book(
            owner_id,
            ImportBookRequest(title="可查的书", format="epub"),
        )

        book = await service.get_book(created.id, owner_id)
        assert book.id == created.id
        assert book.title == "可查的书"

    async def test_get_nonexistent_book_raises(
        self,
        async_session: AsyncSession,
    ) -> None:
        """获取不存在的书籍应抛出 NotFoundError。"""
        service = _make_service(async_session)
        with pytest.raises(NotFoundError, match="书籍不存在"):
            await service.get_book(uuid4(), uuid4())

    async def test_get_other_users_book_raises(
        self,
        async_session: AsyncSession,
    ) -> None:
        """获取其他用户的书籍应抛出 NotFoundError。"""
        service = _make_service(async_session)
        owner_id = uuid4()
        other_id = uuid4()
        created = await service.import_book(
            owner_id,
            ImportBookRequest(title="他人的书", format="epub"),
        )

        with pytest.raises(NotFoundError, match="书籍不存在"):
            await service.get_book(created.id, other_id)


class TestListBooks:
    """验证书籍列表查询。"""

    async def test_list_returns_user_books(
        self,
        async_session: AsyncSession,
    ) -> None:
        """列表应仅返回当前用户的书籍。"""
        service = _make_service(async_session)
        user_id = uuid4()

        await service.import_book(
            user_id,
            ImportBookRequest(title="书1", format="epub"),
        )
        await service.import_book(
            user_id,
            ImportBookRequest(title="书2", format="pdf"),
        )
        await service.import_book(
            uuid4(),
            ImportBookRequest(title="他人的书", format="epub"),
        )

        books, has_more = await service.list_books(user_id)
        assert len(books) == 2
        assert not has_more

    async def test_list_empty_for_new_user(
        self,
        async_session: AsyncSession,
    ) -> None:
        """新用户的书籍列表应为空。"""
        service = _make_service(async_session)
        books, has_more = await service.list_books(uuid4())
        assert books == []
        assert not has_more

    async def test_list_with_pagination(
        self,
        async_session: AsyncSession,
    ) -> None:
        """分页查询应正确返回分页结果。"""
        service = _make_service(async_session)
        user_id = uuid4()

        for i in range(3):
            await service.import_book(
                user_id,
                ImportBookRequest(title=f"分页书{i}", format="epub"),
            )

        page1, has_more = await service.list_books(user_id, limit=2)
        assert len(page1) == 2
        assert has_more is True


class TestUpdateBook:
    """验证书籍更新。"""

    async def test_update_title(
        self,
        async_session: AsyncSession,
    ) -> None:
        """更新标题应仅修改标题字段。"""
        service = _make_service(async_session)
        owner_id = uuid4()
        created = await service.import_book(
            owner_id,
            ImportBookRequest(title="原标题", author="作者", format="epub"),
        )

        updated = await service.update_book(
            created.id,
            owner_id,
            BookUpdateRequest(title="新标题"),
        )
        assert updated.title == "新标题"
        assert updated.author == "作者"  # 未更新的字段保持不变

    async def test_update_multiple_fields(
        self,
        async_session: AsyncSession,
    ) -> None:
        """同时更新多个字段应全部生效。"""
        service = _make_service(async_session)
        owner_id = uuid4()
        created = await service.import_book(
            owner_id,
            ImportBookRequest(title="书名", format="epub"),
        )

        updated = await service.update_book(
            created.id,
            owner_id,
            BookUpdateRequest(
                title="新书名",
                category="小说",
                description="一本好书",
            ),
        )
        assert updated.title == "新书名"
        assert updated.category == "小说"
        assert updated.description == "一本好书"

    async def test_update_nonexistent_raises(
        self,
        async_session: AsyncSession,
    ) -> None:
        """更新不存在的书籍应抛出 NotFoundError。"""
        service = _make_service(async_session)
        with pytest.raises(NotFoundError):
            await service.update_book(
                uuid4(),
                uuid4(),
                BookUpdateRequest(title="无效更新"),
            )

    async def test_update_other_users_book_raises(
        self,
        async_session: AsyncSession,
    ) -> None:
        """更新他人书籍应抛出 NotFoundError。"""
        service = _make_service(async_session)
        owner_id = uuid4()
        other_id = uuid4()
        created = await service.import_book(
            owner_id,
            ImportBookRequest(title="他的书", format="epub"),
        )

        with pytest.raises(NotFoundError):
            await service.update_book(
                created.id,
                other_id,
                BookUpdateRequest(title="篡改"),
            )


class TestDeleteBook:
    """验证书籍删除。"""

    async def test_delete_own_book(
        self,
        async_session: AsyncSession,
    ) -> None:
        """删除自己的书籍应成功。"""
        service = _make_service(async_session)
        owner_id = uuid4()
        created = await service.import_book(
            owner_id,
            ImportBookRequest(title="待删除", format="epub"),
        )

        await service.delete_book(created.id, owner_id)

        # 删除后应查不到
        with pytest.raises(NotFoundError):
            await service.get_book(created.id, owner_id)

    async def test_delete_nonexistent_raises(
        self,
        async_session: AsyncSession,
    ) -> None:
        """删除不存在的书籍应抛出 NotFoundError。"""
        service = _make_service(async_session)
        with pytest.raises(NotFoundError, match="书籍不存在"):
            await service.delete_book(uuid4(), uuid4())

    async def test_delete_other_users_book_raises(
        self,
        async_session: AsyncSession,
    ) -> None:
        """删除他人书籍应抛出 AuthorizationError。"""
        service = _make_service(async_session)
        owner_id = uuid4()
        other_id = uuid4()
        created = await service.import_book(
            owner_id,
            ImportBookRequest(title="他的书", format="epub"),
        )

        with pytest.raises(AuthorizationError):
            await service.delete_book(created.id, other_id)


class TestGetChapters:
    """验证章节查询。"""

    async def test_get_chapters_for_book(
        self,
        async_session: AsyncSession,
    ) -> None:
        """获取书籍章节应返回按顺序排列的章节列表。"""
        service = _make_service(async_session)
        chapter_repo = BookChapterRepository(async_session)
        owner_id = uuid4()

        book = await service.import_book(
            owner_id,
            ImportBookRequest(title="有章节的书", format="epub"),
        )
        await chapter_repo.bulk_create([
            {"book_id": book.id, "chapter_index": 0, "title": "序言"},
            {"book_id": book.id, "chapter_index": 1, "title": "第一章"},
            {"book_id": book.id, "chapter_index": 2, "title": "第二章"},
        ])

        chapters = await service.get_chapters(book.id, owner_id)
        assert len(chapters) == 3
        assert chapters[0].title == "序言"
        assert chapters[2].title == "第二章"

    async def test_get_chapters_empty(
        self,
        async_session: AsyncSession,
    ) -> None:
        """没有章节的书籍应返回空列表。"""
        service = _make_service(async_session)
        owner_id = uuid4()
        book = await service.import_book(
            owner_id,
            ImportBookRequest(title="无章节的书", format="epub"),
        )

        chapters = await service.get_chapters(book.id, owner_id)
        assert chapters == []

    async def test_get_chapters_validates_ownership(
        self,
        async_session: AsyncSession,
    ) -> None:
        """获取他人书籍的章节应抛出 NotFoundError。"""
        service = _make_service(async_session)
        owner_id = uuid4()
        other_id = uuid4()
        book = await service.import_book(
            owner_id,
            ImportBookRequest(title="他的书", format="epub"),
        )

        with pytest.raises(NotFoundError):
            await service.get_chapters(book.id, other_id)


class TestSearchBooks:
    """验证书籍搜索。"""

    async def test_search_by_title(
        self,
        async_session: AsyncSession,
    ) -> None:
        """按标题搜索应返回匹配的书籍。"""
        service = _make_service(async_session)
        user_id = uuid4()

        await service.import_book(
            user_id,
            ImportBookRequest(title="Python 学习指南", format="epub"),
        )
        await service.import_book(
            user_id,
            ImportBookRequest(title="Java 编程", format="pdf"),
        )

        results = await service.search_books(user_id, "Python")
        assert len(results) == 1
        assert results[0].title == "Python 学习指南"

    async def test_search_no_results(
        self,
        async_session: AsyncSession,
    ) -> None:
        """搜索无匹配时应返回空列表。"""
        service = _make_service(async_session)
        user_id = uuid4()

        await service.import_book(
            user_id,
            ImportBookRequest(title="数据结构", format="epub"),
        )

        results = await service.search_books(user_id, "完全不匹配的关键词")
        assert results == []
