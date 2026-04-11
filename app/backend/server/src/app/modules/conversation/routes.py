"""对话模块 API 路由：对话 CRUD、消息发送与查询。"""

from uuid import UUID

from fastapi import APIRouter, Depends

from app.common.auth import get_current_user_id
from app.common.route_helpers import PaginationParams, pagination_params
from app.common.schemas import PaginatedResponse
from app.modules.conversation.deps import get_conversation_service
from app.modules.conversation.models import ConversationCreate, ConversationUpdate, MessageCreate
from app.modules.conversation.schemas import (
    ConversationResponse,
    CreateConversationRequest,
    MessageResponse,
    SendMessageRequest,
    UpdateConversationRequest,
)
from app.modules.conversation.service import ConversationService

router = APIRouter(prefix="/api/conversation", tags=["conversation"])


# -- 消息路由（必须在 {conv_id} 之前定义，避免路径冲突） --
# 注意：消息路由使用 {conv_id} 路径参数，不会与对话路由冲突


# -- 对话路由 --


@router.post("", response_model=ConversationResponse)
async def create_conversation(
    request: CreateConversationRequest,
    user_id: UUID = Depends(get_current_user_id),
    service: ConversationService = Depends(get_conversation_service),
) -> ConversationResponse:
    """创建对话。"""
    data = ConversationCreate(
        book_id=request.book_id,
        title=request.title,
        conversation_type=request.conversation_type,
        context_data=request.context_data,
    )
    conv = await service.create_conversation(user_id, data)
    return ConversationResponse.model_validate(conv, from_attributes=True)


@router.get("", response_model=PaginatedResponse[ConversationResponse])
async def list_conversations(
    pagination: PaginationParams = Depends(pagination_params),
    user_id: UUID = Depends(get_current_user_id),
    service: ConversationService = Depends(get_conversation_service),
) -> PaginatedResponse[ConversationResponse]:
    """查询对话列表（游标分页）。"""
    items, has_more = await service.list_conversations(
        user_id,
        before=pagination.before,
        limit=pagination.limit,
    )
    return PaginatedResponse(
        items=[ConversationResponse.model_validate(c, from_attributes=True) for c in items],
        has_more=has_more,
    )


@router.get("/{conv_id}", response_model=ConversationResponse)
async def get_conversation(
    conv_id: UUID,
    user_id: UUID = Depends(get_current_user_id),
    service: ConversationService = Depends(get_conversation_service),
) -> ConversationResponse:
    """获取对话详情。"""
    conv = await service.get_conversation(user_id, conv_id)
    return ConversationResponse.model_validate(conv, from_attributes=True)


@router.put("/{conv_id}", response_model=ConversationResponse)
async def update_conversation(
    conv_id: UUID,
    request: UpdateConversationRequest,
    user_id: UUID = Depends(get_current_user_id),
    service: ConversationService = Depends(get_conversation_service),
) -> ConversationResponse:
    """更新对话标题。"""
    data = ConversationUpdate.model_validate(request.model_dump(exclude_unset=True))
    conv = await service.update_conversation(user_id, conv_id, data)
    return ConversationResponse.model_validate(conv, from_attributes=True)


@router.post("/{conv_id}/message", response_model=MessageResponse)
async def send_message(
    conv_id: UUID,
    request: SendMessageRequest,
    user_id: UUID = Depends(get_current_user_id),
    service: ConversationService = Depends(get_conversation_service),
) -> MessageResponse:
    """向对话发送消息。"""
    data = MessageCreate(
        role=request.role,
        content=request.content,
        message_metadata=request.metadata,
    )
    msg = await service.send_message(user_id, conv_id, data)
    return MessageResponse.model_validate(msg, from_attributes=True)


@router.get(
    "/{conv_id}/messages",
    response_model=PaginatedResponse[MessageResponse],
)
async def list_messages(
    conv_id: UUID,
    pagination: PaginationParams = Depends(pagination_params),
    user_id: UUID = Depends(get_current_user_id),
    service: ConversationService = Depends(get_conversation_service),
) -> PaginatedResponse[MessageResponse]:
    """查询对话的消息历史（游标分页）。"""
    items, has_more = await service.list_messages(
        user_id,
        conv_id,
        before=pagination.before,
        limit=pagination.limit,
    )
    return PaginatedResponse(
        items=[MessageResponse.model_validate(m, from_attributes=True) for m in items],
        has_more=has_more,
    )
