"""对话模块请求/响应 DTO。"""

import uuid
from datetime import datetime

from pydantic import BaseModel


class CreateConversationRequest(BaseModel):
    """创建对话请求。"""

    book_id: uuid.UUID | None = None
    title: str | None = None
    conversation_type: str = "general"
    context_data: str | None = None


class UpdateConversationRequest(BaseModel):
    """更新对话请求（仅标题）。"""

    title: str | None = None


class ConversationResponse(BaseModel):
    """对话响应。"""

    id: uuid.UUID
    user_id: uuid.UUID
    book_id: uuid.UUID | None
    title: str | None
    conversation_type: str
    context_data: str | None
    message_count: int
    last_message_at: datetime | None
    created_at: datetime
    updated_at: datetime

    model_config = {"from_attributes": True}


class SendMessageRequest(BaseModel):
    """发送消息请求。"""

    role: str
    content: str
    metadata: str | None = None


class MessageResponse(BaseModel):
    """消息响应。"""

    id: uuid.UUID
    conversation_id: uuid.UUID
    role: str
    content: str
    message_metadata: str | None
    created_at: datetime

    model_config = {"from_attributes": True}
