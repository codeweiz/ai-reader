"""笔记模块 API 路由：笔记 CRUD、生词管理、复习查询。"""

from uuid import UUID

from fastapi import APIRouter, Depends, Query, Response

from app.common.auth import get_current_user_id
from app.common.route_helpers import PaginationParams, pagination_params
from app.common.schemas import PaginatedResponse
from app.modules.note.deps import get_note_service
from app.modules.note.models import NoteCreate, NoteUpdate, VocabularyCreate, VocabularyUpdate
from app.modules.note.schemas import (
    AddVocabularyRequest,
    CreateNoteRequest,
    NoteResponse,
    UpdateNoteRequest,
    UpdateVocabularyRequest,
    VocabularyResponse,
)
from app.modules.note.service import NoteService

router = APIRouter(prefix="/api/note", tags=["note"])


# -- 生词路由（必须在 {note_id} 之前定义，避免路径冲突） --


@router.post("/vocabulary", response_model=VocabularyResponse)
async def add_vocabulary(
    request: AddVocabularyRequest,
    user_id: UUID = Depends(get_current_user_id),
    service: NoteService = Depends(get_note_service),
) -> VocabularyResponse:
    """添加生词到生词本。"""
    data = VocabularyCreate(
        book_id=request.book_id,
        word=request.word,
        context_sentence=request.context_sentence,
        chapter_index=request.chapter_index,
        position=request.position,
    )
    vocab = await service.add_vocabulary(user_id, data)
    return VocabularyResponse.model_validate(vocab, from_attributes=True)


@router.get(
    "/vocabulary/review",
    response_model=list[VocabularyResponse],
)
async def list_vocabulary_for_review(
    limit: int = Query(default=20, ge=1, le=100, description="最大返回数量"),
    user_id: UUID = Depends(get_current_user_id),
    service: NoteService = Depends(get_note_service),
) -> list[VocabularyResponse]:
    """查询待复习的生词。"""
    items = await service.list_vocabulary_for_review(user_id, limit=limit)
    return [VocabularyResponse.model_validate(v, from_attributes=True) for v in items]


@router.get(
    "/vocabulary",
    response_model=PaginatedResponse[VocabularyResponse],
)
async def list_vocabulary(
    pagination: PaginationParams = Depends(pagination_params),
    user_id: UUID = Depends(get_current_user_id),
    service: NoteService = Depends(get_note_service),
) -> PaginatedResponse[VocabularyResponse]:
    """查询用户全部生词列表（游标分页）。"""
    items, has_more = await service.list_vocabulary(
        user_id,
        before=pagination.before,
        limit=pagination.limit,
    )
    return PaginatedResponse(
        items=[VocabularyResponse.model_validate(v, from_attributes=True) for v in items],
        has_more=has_more,
    )


@router.put("/vocabulary/{vocab_id}", response_model=VocabularyResponse)
async def update_vocabulary(
    vocab_id: UUID,
    request: UpdateVocabularyRequest,
    user_id: UUID = Depends(get_current_user_id),
    service: NoteService = Depends(get_note_service),
) -> VocabularyResponse:
    """更新生词信息。"""
    data = VocabularyUpdate.model_validate(
        request.model_dump(exclude_unset=True),
    )
    vocab = await service.update_vocabulary(user_id, vocab_id, data)
    return VocabularyResponse.model_validate(vocab, from_attributes=True)


@router.delete("/vocabulary/{vocab_id}", status_code=204)
async def delete_vocabulary(
    vocab_id: UUID,
    user_id: UUID = Depends(get_current_user_id),
    service: NoteService = Depends(get_note_service),
) -> Response:
    """删除生词（软删除）。"""
    await service.delete_vocabulary(user_id, vocab_id)
    return Response(status_code=204)


# -- 笔记路由 --


@router.post("", response_model=NoteResponse)
async def create_note(
    request: CreateNoteRequest,
    user_id: UUID = Depends(get_current_user_id),
    service: NoteService = Depends(get_note_service),
) -> NoteResponse:
    """创建笔记。"""
    data = NoteCreate(
        book_id=request.book_id,
        chapter_index=request.chapter_index,
        content=request.content,
        highlight=request.highlight,
        position_start=request.position_start,
        position_end=request.position_end,
        note_type=request.note_type,
        color=request.color,
    )
    note = await service.create_note(user_id, data)
    return NoteResponse.model_validate(note, from_attributes=True)


@router.get("", response_model=PaginatedResponse[NoteResponse])
async def list_notes(
    book_id: UUID | None = Query(default=None, description="筛选书籍 ID"),
    pagination: PaginationParams = Depends(pagination_params),
    user_id: UUID = Depends(get_current_user_id),
    service: NoteService = Depends(get_note_service),
) -> PaginatedResponse[NoteResponse]:
    """查询笔记列表（支持按书籍筛选，游标分页）。"""
    if book_id is not None:
        items, has_more = await service.list_notes(
            user_id,
            book_id,
            before=pagination.before,
            limit=pagination.limit,
        )
    else:
        items, has_more = await service.list_all_notes(
            user_id,
            before=pagination.before,
            limit=pagination.limit,
        )
    return PaginatedResponse(
        items=[NoteResponse.model_validate(n, from_attributes=True) for n in items],
        has_more=has_more,
    )


@router.get("/{note_id}", response_model=NoteResponse)
async def get_note(
    note_id: UUID,
    user_id: UUID = Depends(get_current_user_id),
    service: NoteService = Depends(get_note_service),
) -> NoteResponse:
    """获取笔记详情。"""
    note = await service.get_note(user_id, note_id)
    return NoteResponse.model_validate(note, from_attributes=True)


@router.put("/{note_id}", response_model=NoteResponse)
async def update_note(
    note_id: UUID,
    request: UpdateNoteRequest,
    user_id: UUID = Depends(get_current_user_id),
    service: NoteService = Depends(get_note_service),
) -> NoteResponse:
    """更新笔记内容或颜色。"""
    data = NoteUpdate.model_validate(request.model_dump(exclude_unset=True))
    note = await service.update_note(user_id, note_id, data)
    return NoteResponse.model_validate(note, from_attributes=True)


@router.delete("/{note_id}", status_code=204)
async def delete_note(
    note_id: UUID,
    user_id: UUID = Depends(get_current_user_id),
    service: NoteService = Depends(get_note_service),
) -> Response:
    """删除笔记（软删除）。"""
    await service.delete_note(user_id, note_id)
    return Response(status_code=204)
