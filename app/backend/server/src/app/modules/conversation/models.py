"""对话模块领域模型，定义 Conversation、Message 及其创建/更新模型。"""

import uuid
from datetime import datetime

from app.common.schemas import AppModel


class Conversation(AppModel):
    """对话领域模型，表示用户与 AI 的一次对话。"""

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


class ConversationCreate(AppModel):
    """对话创建数据。"""

    book_id: uuid.UUID | None = None
    title: str | None = None
    conversation_type: str = "general"
    context_data: str | None = None


class ConversationUpdate(AppModel):
    """对话更新数据（仅允许修改标题）。"""

    title: str | None = None


class Message(AppModel):
    """消息领域模型，表示对话中的一条消息（不可变）。"""

    id: uuid.UUID
    conversation_id: uuid.UUID
    role: str
    content: str
    message_metadata: str | None
    created_at: datetime


class MessageCreate(AppModel):
    """消息创建数据。"""

    role: str
    content: str
    message_metadata: str | None = None
