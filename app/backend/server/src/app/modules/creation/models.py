"""创作模块领域模型，定义 Creation、CreationMaterial 及其创建/更新模型。"""

import uuid
from datetime import datetime

from app.common.schemas import AppModel


class Creation(AppModel):
    """创作领域模型，表示用户的创作草稿。"""

    id: uuid.UUID
    user_id: uuid.UUID
    title: str
    content: str | None
    status: str
    platform: str | None
    word_count: int
    created_at: datetime
    updated_at: datetime


class CreationCreate(AppModel):
    """创作创建数据。"""

    title: str
    content: str | None = None
    status: str = "draft"
    platform: str | None = None
    word_count: int = 0


class CreationUpdate(AppModel):
    """创作更新数据。"""

    title: str | None = None
    content: str | None = None
    status: str | None = None
    platform: str | None = None
    word_count: int | None = None


class CreationMaterial(AppModel):
    """创作素材领域模型，关联笔记/标注等知识来源到创作中。"""

    id: uuid.UUID
    creation_id: uuid.UUID
    source_type: str
    source_id: uuid.UUID
    excerpt: str | None
    sort_order: int
    created_at: datetime
    updated_at: datetime


class CreationMaterialCreate(AppModel):
    """创作素材创建数据。"""

    source_type: str
    source_id: uuid.UUID
    excerpt: str | None = None
    sort_order: int = 0
