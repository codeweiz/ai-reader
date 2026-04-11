"""同步模块 API 路由。"""

from datetime import datetime, timezone

from fastapi import APIRouter

from app.modules.sync.schemas import (
    SyncPullRequest,
    SyncPullResponse,
    SyncPushRequest,
    SyncPushResponse,
)

router = APIRouter(prefix="/api/sync", tags=["sync"])


@router.post("/push", response_model=SyncPushResponse)
async def sync_push(request: SyncPushRequest) -> SyncPushResponse:
    """接收客户端推送的变更。

    客户端将离线期间积累的变更批量推送到云端。
    冲突采用时间戳优先策略，双版本保留让客户端决定。
    """
    # TODO: 接入 SyncService 处理变更和冲突检测
    return SyncPushResponse(
        applied=len(request.items),
        conflicts=[],
    )


@router.post("/pull", response_model=SyncPullResponse)
async def sync_pull(request: SyncPullRequest) -> SyncPullResponse:
    """返回客户端缺失的云端变更。

    客户端提供上次同步时间，服务端返回此后的所有变更。
    """
    # TODO: 接入 SyncService 查询变更
    return SyncPullResponse(
        changes=[],
        server_timestamp=datetime.now(timezone.utc),
    )
