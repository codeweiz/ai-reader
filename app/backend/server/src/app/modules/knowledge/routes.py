"""知识模块 API 路由：知识关联 CRUD、主题卡片管理。"""

from uuid import UUID

from fastapi import APIRouter, Depends, Response

from app.common.auth import get_current_user_id
from app.common.route_helpers import PaginationParams, pagination_params
from app.common.schemas import PaginatedResponse
from app.modules.knowledge.deps import get_knowledge_service
from app.modules.knowledge.models import (
    KnowledgeLinkCreate,
    ThemeCardCreate,
    ThemeCardItemCreate,
    ThemeCardUpdate,
)
from app.modules.knowledge.schemas import (
    AddThemeCardItemRequest,
    CreateKnowledgeLinkRequest,
    CreateThemeCardRequest,
    KnowledgeLinkResponse,
    ThemeCardItemResponse,
    ThemeCardResponse,
    UpdateThemeCardRequest,
)
from app.modules.knowledge.service import KnowledgeService

router = APIRouter(prefix="/api/knowledge", tags=["knowledge"])


# -- 知识关联路由 --


@router.post("/link", response_model=KnowledgeLinkResponse)
async def create_link(
    request: CreateKnowledgeLinkRequest,
    user_id: UUID = Depends(get_current_user_id),
    service: KnowledgeService = Depends(get_knowledge_service),
) -> KnowledgeLinkResponse:
    """创建知识关联。"""
    data = KnowledgeLinkCreate(
        source_type=request.source_type,
        source_id=request.source_id,
        target_type=request.target_type,
        target_id=request.target_id,
        relationship_type=request.relationship_type,
        similarity_score=request.similarity_score,
        description=request.description,
    )
    link = await service.create_link(user_id, data)
    return KnowledgeLinkResponse.model_validate(link, from_attributes=True)


@router.get(
    "/link",
    response_model=PaginatedResponse[KnowledgeLinkResponse],
)
async def list_links(
    pagination: PaginationParams = Depends(pagination_params),
    user_id: UUID = Depends(get_current_user_id),
    service: KnowledgeService = Depends(get_knowledge_service),
) -> PaginatedResponse[KnowledgeLinkResponse]:
    """查询知识关联列表（游标分页）。"""
    items, has_more = await service.list_links(
        user_id,
        before=pagination.before,
        limit=pagination.limit,
    )
    return PaginatedResponse(
        items=[KnowledgeLinkResponse.model_validate(link, from_attributes=True) for link in items],
        has_more=has_more,
    )


@router.delete("/link/{link_id}", status_code=204)
async def delete_link(
    link_id: UUID,
    user_id: UUID = Depends(get_current_user_id),
    service: KnowledgeService = Depends(get_knowledge_service),
) -> Response:
    """删除知识关联。"""
    await service.delete_link(user_id, link_id)
    return Response(status_code=204)


# -- 主题卡片路由 --


@router.post("/card", response_model=ThemeCardResponse)
async def create_card(
    request: CreateThemeCardRequest,
    user_id: UUID = Depends(get_current_user_id),
    service: KnowledgeService = Depends(get_knowledge_service),
) -> ThemeCardResponse:
    """创建主题卡片。"""
    data = ThemeCardCreate(
        title=request.title,
        description=request.description,
        topic=request.topic,
        cover_image_url=request.cover_image_url,
        ai_summary=request.ai_summary,
    )
    card = await service.create_card(user_id, data)
    return ThemeCardResponse.model_validate(card, from_attributes=True)


@router.get(
    "/card",
    response_model=PaginatedResponse[ThemeCardResponse],
)
async def list_cards(
    pagination: PaginationParams = Depends(pagination_params),
    user_id: UUID = Depends(get_current_user_id),
    service: KnowledgeService = Depends(get_knowledge_service),
) -> PaginatedResponse[ThemeCardResponse]:
    """查询主题卡片列表（游标分页）。"""
    items, has_more = await service.list_cards(
        user_id,
        before=pagination.before,
        limit=pagination.limit,
    )
    return PaginatedResponse(
        items=[ThemeCardResponse.model_validate(c, from_attributes=True) for c in items],
        has_more=has_more,
    )


@router.get("/card/{card_id}", response_model=ThemeCardResponse)
async def get_card(
    card_id: UUID,
    user_id: UUID = Depends(get_current_user_id),
    service: KnowledgeService = Depends(get_knowledge_service),
) -> ThemeCardResponse:
    """获取主题卡片详情。"""
    card = await service.get_card(user_id, card_id)
    return ThemeCardResponse.model_validate(card, from_attributes=True)


@router.put("/card/{card_id}", response_model=ThemeCardResponse)
async def update_card(
    card_id: UUID,
    request: UpdateThemeCardRequest,
    user_id: UUID = Depends(get_current_user_id),
    service: KnowledgeService = Depends(get_knowledge_service),
) -> ThemeCardResponse:
    """更新主题卡片。"""
    data = ThemeCardUpdate.model_validate(request.model_dump(exclude_unset=True))
    card = await service.update_card(user_id, card_id, data)
    return ThemeCardResponse.model_validate(card, from_attributes=True)


@router.post(
    "/card/{card_id}/item",
    response_model=ThemeCardItemResponse,
)
async def add_card_item(
    card_id: UUID,
    request: AddThemeCardItemRequest,
    user_id: UUID = Depends(get_current_user_id),
    service: KnowledgeService = Depends(get_knowledge_service),
) -> ThemeCardItemResponse:
    """向主题卡片添加条目。"""
    data = ThemeCardItemCreate(
        source_type=request.source_type,
        source_id=request.source_id,
        sort_order=request.sort_order,
    )
    item = await service.add_card_item(user_id, card_id, data)
    return ThemeCardItemResponse.model_validate(item, from_attributes=True)


@router.get(
    "/card/{card_id}/items",
    response_model=PaginatedResponse[ThemeCardItemResponse],
)
async def list_card_items(
    card_id: UUID,
    pagination: PaginationParams = Depends(pagination_params),
    user_id: UUID = Depends(get_current_user_id),
    service: KnowledgeService = Depends(get_knowledge_service),
) -> PaginatedResponse[ThemeCardItemResponse]:
    """查询主题卡片条目列表。"""
    items, has_more = await service.list_card_items(
        user_id,
        card_id,
        before=pagination.before,
        limit=pagination.limit,
    )
    return PaginatedResponse(
        items=[ThemeCardItemResponse.model_validate(i, from_attributes=True) for i in items],
        has_more=has_more,
    )


@router.delete("/card/{card_id}/item/{item_id}", status_code=204)
async def remove_card_item(
    card_id: UUID,
    item_id: UUID,
    user_id: UUID = Depends(get_current_user_id),
    service: KnowledgeService = Depends(get_knowledge_service),
) -> Response:
    """从主题卡片移除条目。"""
    await service.remove_card_item(user_id, card_id, item_id)
    return Response(status_code=204)
