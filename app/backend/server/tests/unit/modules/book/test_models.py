"""书籍模块领域模型验证测试。"""

from datetime import datetime, timezone
from uuid import uuid4

from app.modules.book.models import Book, BookChapter, BookCreate, BookUpdate, ChapterCreate


class TestBook:
    """验证 Book 领域模型。"""

    def test_valid_book(self) -> None:
        """应能创建包含完整字段的 Book 模型。"""
        now = datetime.now(tz=timezone.utc)
        book = Book(
            id=uuid4(),
            title="测试书籍",
            author="作者",
            cover_url=None,
            format="epub",
            language="zh",
            category="小说",
            description="描述",
            publisher="出版社",
            isbn="1234567890",
            published_date="2024-01-01",
            total_chapters=10,
            file_path="/path/to/file",
            file_size=1024,
            ai_index_status="pending",
            owner_id=uuid4(),
            created_at=now,
            updated_at=now,
            deleted_at=None,
        )
        assert book.title == "测试书籍"
        assert book.format == "epub"
        assert book.deleted_at is None

    def test_nullable_fields(self) -> None:
        """可空字段应接受 None。"""
        now = datetime.now(tz=timezone.utc)
        book = Book(
            id=uuid4(),
            title="书名",
            author=None,
            cover_url=None,
            format="pdf",
            language=None,
            category=None,
            description=None,
            publisher=None,
            isbn=None,
            published_date=None,
            total_chapters=0,
            file_path=None,
            file_size=0,
            ai_index_status="pending",
            owner_id=uuid4(),
            created_at=now,
            updated_at=now,
            deleted_at=None,
        )
        assert book.author is None
        assert book.language is None

    def test_from_attributes_enabled(self) -> None:
        """应支持从 ORM 对象构造。"""
        assert Book.model_config.get("from_attributes") is True


class TestBookCreate:
    """验证 BookCreate 模型。"""

    def test_minimal_create(self) -> None:
        """仅提供必填字段应通过验证。"""
        data = BookCreate(title="新书", format="epub")
        assert data.title == "新书"
        assert data.author is None
        assert data.language is None

    def test_full_create(self) -> None:
        """提供所有字段应通过验证。"""
        data = BookCreate(
            title="新书",
            author="作者",
            format="pdf",
            language="en",
            category="科技",
            description="好书",
        )
        assert data.author == "作者"
        assert data.category == "科技"


class TestBookUpdate:
    """验证 BookUpdate 模型。"""

    def test_all_fields_optional(self) -> None:
        """所有字段应为可选。"""
        data = BookUpdate()
        assert data.title is None
        assert data.author is None

    def test_partial_update(self) -> None:
        """部分更新只设置指定字段。"""
        data = BookUpdate(title="新标题")
        dumped = data.model_dump(exclude_unset=True)
        assert dumped == {"title": "新标题"}

    def test_exclude_unset_works(self) -> None:
        """未设置的字段不应出现在 dump 结果中。"""
        data = BookUpdate(category="小说")
        dumped = data.model_dump(exclude_unset=True)
        assert "title" not in dumped
        assert "category" in dumped


class TestBookChapter:
    """验证 BookChapter 领域模型。"""

    def test_valid_chapter(self) -> None:
        """应能创建包含完整字段的章节模型。"""
        now = datetime.now(tz=timezone.utc)
        chapter = BookChapter(
            id=uuid4(),
            book_id=uuid4(),
            parent_id=None,
            chapter_index=1,
            depth=0,
            title="第一章",
            word_count=5000,
            content_ref="chapter_1.html",
            created_at=now,
            updated_at=now,
        )
        assert chapter.title == "第一章"
        assert chapter.parent_id is None

    def test_from_attributes_enabled(self) -> None:
        """应支持从 ORM 对象构造。"""
        assert BookChapter.model_config.get("from_attributes") is True


class TestChapterCreate:
    """验证 ChapterCreate 模型。"""

    def test_minimal_create(self) -> None:
        """仅提供必填字段应通过验证。"""
        data = ChapterCreate(
            book_id=uuid4(),
            chapter_index=0,
            title="序章",
        )
        assert data.depth == 0
        assert data.word_count == 0
        assert data.parent_id is None
        assert data.content_ref is None

    def test_full_create(self) -> None:
        """提供所有字段应通过验证。"""
        book_id = uuid4()
        parent_id = uuid4()
        data = ChapterCreate(
            book_id=book_id,
            parent_id=parent_id,
            chapter_index=2,
            depth=1,
            title="第二章",
            word_count=3000,
            content_ref="ch2.html",
        )
        assert data.book_id == book_id
        assert data.parent_id == parent_id
        assert data.word_count == 3000
