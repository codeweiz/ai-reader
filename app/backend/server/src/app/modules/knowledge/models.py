"""知识模块领域模型，定义 KnowledgeLink、ThemeCard、ThemeCardItem 及创建/更新模型。"""

import uuid
from datetime import datetime

from app.common.schemas import AppModel


class KnowledgeLink(AppModel):
    """知识关联领域模型，表示跨书语义关联关系。"""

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


class KnowledgeLinkCreate(AppModel):
    """知识关联创建数据。"""

    source_type: str
    source_id: uuid.UUID
    target_type: str
    target_id: uuid.UUID
    relationship_type: str
    similarity_score: float | None = None
    description: str | None = None


class ThemeCard(AppModel):
    """主题卡片领域模型，自动聚合跨书知识点形成主题。"""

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


class ThemeCardCreate(AppModel):
    """主题卡片创建数据。"""

    title: str
    description: str | None = None
    topic: str | None = None
    cover_image_url: str | None = None
    ai_summary: str | None = None


class ThemeCardUpdate(AppModel):
    """主题卡片更新数据。"""

    title: str | None = None
    description: str | None = None
    topic: str | None = None
    cover_image_url: str | None = None
    ai_summary: str | None = None


class ThemeCardItem(AppModel):
    """主题卡片条目领域模型，记录卡片中引用的知识来源。"""

    id: uuid.UUID
    theme_card_id: uuid.UUID
    source_type: str
    source_id: uuid.UUID
    sort_order: int
    created_at: datetime


class ThemeCardItemCreate(AppModel):
    """主题卡片条目创建数据。"""

    source_type: str
    source_id: uuid.UUID
    sort_order: int = 0
