"""书籍模块依赖注入。"""

from fastapi import Depends
from sqlalchemy.ext.asyncio import AsyncSession

from app.common.db import get_db
from app.modules.book.repository import BookChapterRepository, BookRepository
from app.modules.book.service import BookService


def get_book_service(
    session: AsyncSession = Depends(get_db),
) -> BookService:
    """组装书籍服务，注入书籍仓储和章节仓储。"""
    book_repo = BookRepository(session)
    chapter_repo = BookChapterRepository(session)
    return BookService(book_repo, chapter_repo)
