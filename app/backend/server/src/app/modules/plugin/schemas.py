"""插件模块请求/响应 DTO。"""

import uuid
from datetime import datetime

from pydantic import BaseModel


class RegisterPluginRequest(BaseModel):
    """注册插件请求。"""

    name: str
    version: str
    description: str | None = None
    author: str | None = None
    source_url: str | None = None
    config: str | None = None
    is_enabled: bool = True


class PluginUpdateRequest(BaseModel):
    """更新插件请求。"""

    name: str | None = None
    version: str | None = None
    description: str | None = None
    author: str | None = None
    source_url: str | None = None
    config: str | None = None


class TogglePluginRequest(BaseModel):
    """启用/禁用插件请求。"""

    is_enabled: bool


class PluginResponse(BaseModel):
    """插件响应。"""

    id: uuid.UUID
    user_id: uuid.UUID
    name: str
    version: str
    description: str | None
    author: str | None
    source_url: str | None
    config: str | None
    is_enabled: bool
    installed_at: datetime
    created_at: datetime
    updated_at: datetime

    model_config = {"from_attributes": True}
