"""书籍模块 API 路由。"""

from uuid import UUID

from fastapi import APIRouter, Depends, Response, status

from app.common.auth import get_current_user_id
from app.common.route_helpers import PaginationParams, pagination_params
from app.common.schemas import PaginatedResponse
from app.modules.book.deps import get_book_service
from app.modules.book.schemas import (
    BookChapterResponse,
    BookResponse,
    BookSummaryResponse,
    BookUpdateRequest,
    ImportBookRequest,
)
from app.modules.book.service import BookService

router = APIRouter(prefix="/api/book", tags=["book"])


@router.post(
    "",
    response_model=BookResponse,
    status_code=status.HTTP_201_CREATED,
)
async def import_book(
    body: ImportBookRequest,
    user_id: UUID = Depends(get_current_user_id),
    service: BookService = Depends(get_book_service),
) -> BookResponse:
    """导入一本新书到用户书架。"""
    book = await service.import_book(user_id, body)
    return BookResponse.model_validate(book.model_dump())


@router.get(
    "",
    response_model=PaginatedResponse[BookSummaryResponse],
)
async def list_books(
    pagination: PaginationParams = Depends(pagination_params),
    user_id: UUID = Depends(get_current_user_id),
    service: BookService = Depends(get_book_service),
) -> PaginatedResponse[BookSummaryResponse]:
    """获取用户书架上的书籍列表（游标分页）。"""
    books, has_more = await service.list_books(
        user_id,
        before=pagination.before,
        limit=pagination.limit,
    )
    items = [BookSummaryResponse.model_validate(b.model_dump()) for b in books]
    return PaginatedResponse(items=items, has_more=has_more)


@router.get(
    "/search",
    response_model=list[BookSummaryResponse],
)
async def search_books(
    q: str,
    user_id: UUID = Depends(get_current_user_id),
    service: BookService = Depends(get_book_service),
) -> list[BookSummaryResponse]:
    """按关键词搜索用户的书籍。"""
    books = await service.search_books(user_id, q)
    return [BookSummaryResponse.model_validate(b.model_dump()) for b in books]


@router.get(
    "/{book_id}",
    response_model=BookResponse,
)
async def get_book(
    book_id: UUID,
    user_id: UUID = Depends(get_current_user_id),
    service: BookService = Depends(get_book_service),
) -> BookResponse:
    """获取指定书籍的详细信息。"""
    book = await service.get_book(book_id, user_id)
    return BookResponse.model_validate(book.model_dump())


@router.put(
    "/{book_id}",
    response_model=BookResponse,
)
async def update_book(
    book_id: UUID,
    body: BookUpdateRequest,
    user_id: UUID = Depends(get_current_user_id),
    service: BookService = Depends(get_book_service),
) -> BookResponse:
    """更新指定书籍的信息。"""
    book = await service.update_book(book_id, user_id, body)
    return BookResponse.model_validate(book.model_dump())


@router.delete(
    "/{book_id}",
    status_code=status.HTTP_204_NO_CONTENT,
)
async def delete_book(
    book_id: UUID,
    user_id: UUID = Depends(get_current_user_id),
    service: BookService = Depends(get_book_service),
) -> Response:
    """软删除指定书籍。"""
    await service.delete_book(book_id, user_id)
    return Response(status_code=status.HTTP_204_NO_CONTENT)


@router.get(
    "/{book_id}/chapters",
    response_model=list[BookChapterResponse],
)
async def get_chapters(
    book_id: UUID,
    user_id: UUID = Depends(get_current_user_id),
    service: BookService = Depends(get_book_service),
) -> list[BookChapterResponse]:
    """获取指定书籍的章节列表。"""
    chapters = await service.get_chapters(book_id, user_id)
    return [BookChapterResponse.model_validate(c.model_dump()) for c in chapters]
