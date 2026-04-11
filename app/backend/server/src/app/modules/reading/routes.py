"""阅读模块 API 路由：阅读进度、书签、阅读统计。"""

from uuid import UUID

from fastapi import APIRouter, Depends, status

from app.common.auth import get_current_user_id
from app.common.route_helpers import PaginationParams, pagination_params
from app.common.schemas import PaginatedResponse
from app.modules.reading.deps import get_reading_service
from app.modules.reading.models import BookmarkCreate, ReadingProgressUpsert
from app.modules.reading.schemas import (
    BookmarkResponse,
    CreateBookmarkRequest,
    ReadingProgressResponse,
    ReadingStatsResponse,
    UpdateProgressRequest,
)
from app.modules.reading.service import ReadingService

router = APIRouter(prefix="/api/reading", tags=["reading"])


# -- 阅读进度 --


@router.put(
    "/progress/{book_id}",
    response_model=ReadingProgressResponse,
)
async def update_progress(
    book_id: UUID,
    body: UpdateProgressRequest,
    user_id: UUID = Depends(get_current_user_id),
    service: ReadingService = Depends(get_reading_service),
) -> ReadingProgressResponse:
    """更新指定书籍的阅读进度（不存在时自动创建）。"""
    data = ReadingProgressUpsert(**body.model_dump(exclude_unset=True))
    progress = await service.update_progress(user_id, book_id, data)
    return ReadingProgressResponse.model_validate(progress)


@router.get(
    "/progress/{book_id}",
    response_model=ReadingProgressResponse,
)
async def get_progress(
    book_id: UUID,
    user_id: UUID = Depends(get_current_user_id),
    service: ReadingService = Depends(get_reading_service),
) -> ReadingProgressResponse:
    """获取指定书籍的阅读进度。"""
    progress = await service.get_progress(user_id, book_id)
    return ReadingProgressResponse.model_validate(progress)


@router.get(
    "/progress",
    response_model=PaginatedResponse[ReadingProgressResponse],
)
async def list_recent_reads(
    pagination: PaginationParams = Depends(pagination_params),
    user_id: UUID = Depends(get_current_user_id),
    service: ReadingService = Depends(get_reading_service),
) -> PaginatedResponse[ReadingProgressResponse]:
    """获取最近阅读列表（按最后阅读时间倒序）。"""
    items, has_more = await service.list_recent_reads(
        user_id,
        before=pagination.before,
        limit=pagination.limit,
    )
    return PaginatedResponse(
        items=[ReadingProgressResponse.model_validate(p) for p in items],
        has_more=has_more,
    )


# -- 书签 --


@router.post(
    "/bookmark",
    response_model=BookmarkResponse,
    status_code=status.HTTP_201_CREATED,
)
async def create_bookmark(
    body: CreateBookmarkRequest,
    user_id: UUID = Depends(get_current_user_id),
    service: ReadingService = Depends(get_reading_service),
) -> BookmarkResponse:
    """创建书签。"""
    data = BookmarkCreate(**body.model_dump())
    bookmark = await service.create_bookmark(user_id, data)
    return BookmarkResponse.model_validate(bookmark)


@router.get(
    "/bookmark",
    response_model=PaginatedResponse[BookmarkResponse],
)
async def list_bookmarks(
    book_id: UUID,
    pagination: PaginationParams = Depends(pagination_params),
    user_id: UUID = Depends(get_current_user_id),
    service: ReadingService = Depends(get_reading_service),
) -> PaginatedResponse[BookmarkResponse]:
    """获取指定书籍的书签列表。"""
    items, has_more = await service.list_bookmarks(
        user_id,
        book_id,
        before=pagination.before,
        limit=pagination.limit,
    )
    return PaginatedResponse(
        items=[BookmarkResponse.model_validate(b) for b in items],
        has_more=has_more,
    )


@router.delete(
    "/bookmark/{bookmark_id}",
    status_code=status.HTTP_204_NO_CONTENT,
)
async def delete_bookmark(
    bookmark_id: UUID,
    user_id: UUID = Depends(get_current_user_id),
    service: ReadingService = Depends(get_reading_service),
) -> None:
    """删除书签（软删除）。"""
    await service.delete_bookmark(user_id, bookmark_id)


# -- 阅读统计 --


@router.get(
    "/stats/{book_id}",
    response_model=ReadingStatsResponse,
)
async def get_stats(
    book_id: UUID,
    user_id: UUID = Depends(get_current_user_id),
    service: ReadingService = Depends(get_reading_service),
) -> ReadingStatsResponse:
    """获取指定书籍的阅读统计。"""
    stats = await service.get_stats(user_id, book_id)
    return ReadingStatsResponse.model_validate(stats)
