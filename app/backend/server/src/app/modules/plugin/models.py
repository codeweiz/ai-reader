"""插件模块领域模型，定义 Plugin 及其创建/更新模型。"""

import uuid
from datetime import datetime

from app.common.schemas import AppModel


class Plugin(AppModel):
    """插件领域模型，表示书源插件的注册信息。"""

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


class PluginCreate(AppModel):
    """插件创建数据。"""

    name: str
    version: str
    description: str | None = None
    author: str | None = None
    source_url: str | None = None
    config: str | None = None
    is_enabled: bool = True


class PluginUpdate(AppModel):
    """插件更新数据。"""

    name: str | None = None
    version: str | None = None
    description: str | None = None
    author: str | None = None
    source_url: str | None = None
    config: str | None = None
