"""创作模块请求/响应 DTO。"""

import uuid
from datetime import datetime

from pydantic import BaseModel


class CreateCreationRequest(BaseModel):
    """创建创作请求。"""

    title: str
    content: str | None = None
    status: str = "draft"
    platform: str | None = None
    word_count: int = 0


class UpdateCreationRequest(BaseModel):
    """更新创作请求。"""

    title: str | None = None
    content: str | None = None
    status: str | None = None
    platform: str | None = None
    word_count: int | None = None


class CreationResponse(BaseModel):
    """创作响应。"""

    id: uuid.UUID
    user_id: uuid.UUID
    title: str
    content: str | None
    status: str
    platform: str | None
    word_count: int
    created_at: datetime
    updated_at: datetime

    model_config = {"from_attributes": True}


class AddMaterialRequest(BaseModel):
    """添加素材请求。"""

    source_type: str
    source_id: uuid.UUID
    excerpt: str | None = None
    sort_order: int = 0


class CreationMaterialResponse(BaseModel):
    """创作素材响应。"""

    id: uuid.UUID
    creation_id: uuid.UUID
    source_type: str
    source_id: uuid.UUID
    excerpt: str | None
    sort_order: int
    created_at: datetime
    updated_at: datetime

    model_config = {"from_attributes": True}
