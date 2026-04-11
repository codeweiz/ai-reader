"""同步模块请求/响应 DTO。"""

from datetime import datetime

from pydantic import BaseModel


class SyncChangeItem(BaseModel):
    """单条同步变更记录。"""

    entity_type: str  # 实体类型：book, note, bookmark, reading_progress 等
    entity_id: str  # 实体 UUID
    action: str  # 操作类型：create, update, delete
    data: dict  # 变更数据
    client_timestamp: datetime  # 客户端变更时间


class SyncConflictItem(BaseModel):
    """同步冲突记录。"""

    entity_type: str
    entity_id: str
    client_data: dict
    server_data: dict
    client_timestamp: datetime
    server_timestamp: datetime


class SyncPushRequest(BaseModel):
    """客户端推送变更请求。"""

    device_id: str  # 设备标识
    items: list[SyncChangeItem]


class SyncPushResponse(BaseModel):
    """推送变更响应。"""

    applied: int  # 成功应用的变更数
    conflicts: list[SyncConflictItem]  # 冲突列表


class SyncPullRequest(BaseModel):
    """拉取云端变更请求。"""

    device_id: str
    since: datetime  # 上次同步时间


class SyncPullResponse(BaseModel):
    """拉取云端变更响应。"""

    changes: list[SyncChangeItem]
    server_timestamp: datetime  # 服务端当前时间，客户端下次作为 since 参数
