"""知识模块请求/响应 DTO。"""

import uuid
from datetime import datetime

from pydantic import BaseModel


class CreateKnowledgeLinkRequest(BaseModel):
    """创建知识关联请求。"""

    source_type: str
    source_id: uuid.UUID
    target_type: str
    target_id: uuid.UUID
    relationship_type: str
    similarity_score: float | None = None
    description: str | None = None


class KnowledgeLinkResponse(BaseModel):
    """知识关联响应。"""

    id: uuid.UUID
    user_id: uuid.UUID
    source_type: str
    source_id: uuid.UUID
    target_type: str
    target_id: uuid.UUID
    relationship_type: str
    similarity_score: float | None
    description: str | None
    created_at: datetime
    updated_at: datetime

    model_config = {"from_attributes": True}


class CreateThemeCardRequest(BaseModel):
    """创建主题卡片请求。"""

    title: str
    description: str | None = None
    topic: str | None = None
    cover_image_url: str | None = None
    ai_summary: str | None = None


class UpdateThemeCardRequest(BaseModel):
    """更新主题卡片请求。"""

    title: str | None = None
    description: str | None = None
    topic: str | None = None
    cover_image_url: str | None = None
    ai_summary: str | None = None


class ThemeCardResponse(BaseModel):
    """主题卡片响应。"""

    id: uuid.UUID
    user_id: uuid.UUID
    title: str
    description: str | None
    topic: str | None
    cover_image_url: str | None
    ai_summary: str | None
    item_count: int
    created_at: datetime
    updated_at: datetime

    model_config = {"from_attributes": True}


class AddThemeCardItemRequest(BaseModel):
    """添加主题卡片条目请求。"""

    source_type: str
    source_id: uuid.UUID
    sort_order: int = 0


class ThemeCardItemResponse(BaseModel):
    """主题卡片条目响应。"""

    id: uuid.UUID
    theme_card_id: uuid.UUID
    source_type: str
    source_id: uuid.UUID
    sort_order: int
    created_at: datetime

    model_config = {"from_attributes": True}
