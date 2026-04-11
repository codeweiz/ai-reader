"""插件模块 API 路由：插件注册、CRUD、启用/禁用。"""

from uuid import UUID

from fastapi import APIRouter, Depends, Response

from app.common.auth import get_current_user_id
from app.common.route_helpers import PaginationParams, pagination_params
from app.common.schemas import PaginatedResponse
from app.modules.plugin.deps import get_plugin_service
from app.modules.plugin.models import PluginCreate, PluginUpdate
from app.modules.plugin.schemas import (
    PluginResponse,
    PluginUpdateRequest,
    RegisterPluginRequest,
    TogglePluginRequest,
)
from app.modules.plugin.service import PluginService

router = APIRouter(prefix="/api/plugin", tags=["plugin"])


@router.post("", response_model=PluginResponse)
async def register_plugin(
    request: RegisterPluginRequest,
    user_id: UUID = Depends(get_current_user_id),
    service: PluginService = Depends(get_plugin_service),
) -> PluginResponse:
    """注册新插件。"""
    data = PluginCreate(
        name=request.name,
        version=request.version,
        description=request.description,
        author=request.author,
        source_url=request.source_url,
        config=request.config,
        is_enabled=request.is_enabled,
    )
    plugin = await service.register_plugin(user_id, data)
    return PluginResponse.model_validate(plugin, from_attributes=True)


@router.get("", response_model=PaginatedResponse[PluginResponse])
async def list_plugins(
    pagination: PaginationParams = Depends(pagination_params),
    user_id: UUID = Depends(get_current_user_id),
    service: PluginService = Depends(get_plugin_service),
) -> PaginatedResponse[PluginResponse]:
    """查询插件列表（游标分页）。"""
    items, has_more = await service.list_plugins(
        user_id,
        before=pagination.before,
        limit=pagination.limit,
    )
    return PaginatedResponse(
        items=[PluginResponse.model_validate(p, from_attributes=True) for p in items],
        has_more=has_more,
    )


@router.get("/{plugin_id}", response_model=PluginResponse)
async def get_plugin(
    plugin_id: UUID,
    user_id: UUID = Depends(get_current_user_id),
    service: PluginService = Depends(get_plugin_service),
) -> PluginResponse:
    """获取插件详情。"""
    plugin = await service.get_plugin(user_id, plugin_id)
    return PluginResponse.model_validate(plugin, from_attributes=True)


@router.put("/{plugin_id}", response_model=PluginResponse)
async def update_plugin(
    plugin_id: UUID,
    request: PluginUpdateRequest,
    user_id: UUID = Depends(get_current_user_id),
    service: PluginService = Depends(get_plugin_service),
) -> PluginResponse:
    """更新插件信息。"""
    data = PluginUpdate.model_validate(request.model_dump(exclude_unset=True))
    plugin = await service.update_plugin(user_id, plugin_id, data)
    return PluginResponse.model_validate(plugin, from_attributes=True)


@router.put("/{plugin_id}/toggle", response_model=PluginResponse)
async def toggle_plugin(
    plugin_id: UUID,
    request: TogglePluginRequest,
    user_id: UUID = Depends(get_current_user_id),
    service: PluginService = Depends(get_plugin_service),
) -> PluginResponse:
    """启用/禁用插件。"""
    plugin = await service.toggle_plugin(user_id, plugin_id, request.is_enabled)
    return PluginResponse.model_validate(plugin, from_attributes=True)


@router.delete("/{plugin_id}", status_code=204)
async def delete_plugin(
    plugin_id: UUID,
    user_id: UUID = Depends(get_current_user_id),
    service: PluginService = Depends(get_plugin_service),
) -> Response:
    """删除插件（软删除）。"""
    await service.delete_plugin(user_id, plugin_id)
    return Response(status_code=204)
