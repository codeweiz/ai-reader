"""创作模块 API 路由：创作 CRUD、素材管理。"""

from uuid import UUID

from fastapi import APIRouter, Depends, Response

from app.common.auth import get_current_user_id
from app.common.route_helpers import PaginationParams, pagination_params
from app.common.schemas import PaginatedResponse
from app.modules.creation.deps import get_creation_service
from app.modules.creation.models import (
    CreationCreate,
    CreationMaterialCreate,
    CreationUpdate,
)
from app.modules.creation.schemas import (
    AddMaterialRequest,
    CreateCreationRequest,
    CreationMaterialResponse,
    CreationResponse,
    UpdateCreationRequest,
)
from app.modules.creation.service import CreationService

router = APIRouter(prefix="/api/creation", tags=["creation"])


# -- 素材路由（子资源路由放在 /{id} 之前避免冲突） --
# 注意：素材路由使用 /{creation_id}/material 路径，不会与创作路由冲突


# -- 创作路由 --


@router.post("", response_model=CreationResponse)
async def create_creation(
    request: CreateCreationRequest,
    user_id: UUID = Depends(get_current_user_id),
    service: CreationService = Depends(get_creation_service),
) -> CreationResponse:
    """创建创作草稿。"""
    data = CreationCreate(
        title=request.title,
        content=request.content,
        status=request.status,
        platform=request.platform,
        word_count=request.word_count,
    )
    creation = await service.create_creation(user_id, data)
    return CreationResponse.model_validate(creation, from_attributes=True)


@router.get("", response_model=PaginatedResponse[CreationResponse])
async def list_creations(
    pagination: PaginationParams = Depends(pagination_params),
    user_id: UUID = Depends(get_current_user_id),
    service: CreationService = Depends(get_creation_service),
) -> PaginatedResponse[CreationResponse]:
    """查询创作列表（游标分页）。"""
    items, has_more = await service.list_creations(
        user_id,
        before=pagination.before,
        limit=pagination.limit,
    )
    return PaginatedResponse(
        items=[CreationResponse.model_validate(c, from_attributes=True) for c in items],
        has_more=has_more,
    )


@router.get("/{creation_id}", response_model=CreationResponse)
async def get_creation(
    creation_id: UUID,
    user_id: UUID = Depends(get_current_user_id),
    service: CreationService = Depends(get_creation_service),
) -> CreationResponse:
    """获取创作详情。"""
    creation = await service.get_creation(user_id, creation_id)
    return CreationResponse.model_validate(creation, from_attributes=True)


@router.put("/{creation_id}", response_model=CreationResponse)
async def update_creation(
    creation_id: UUID,
    request: UpdateCreationRequest,
    user_id: UUID = Depends(get_current_user_id),
    service: CreationService = Depends(get_creation_service),
) -> CreationResponse:
    """更新创作。"""
    data = CreationUpdate.model_validate(request.model_dump(exclude_unset=True))
    creation = await service.update_creation(user_id, creation_id, data)
    return CreationResponse.model_validate(creation, from_attributes=True)


@router.delete("/{creation_id}", status_code=204)
async def delete_creation(
    creation_id: UUID,
    user_id: UUID = Depends(get_current_user_id),
    service: CreationService = Depends(get_creation_service),
) -> Response:
    """删除创作（软删除）。"""
    await service.delete_creation(user_id, creation_id)
    return Response(status_code=204)


@router.post(
    "/{creation_id}/material",
    response_model=CreationMaterialResponse,
)
async def add_material(
    creation_id: UUID,
    request: AddMaterialRequest,
    user_id: UUID = Depends(get_current_user_id),
    service: CreationService = Depends(get_creation_service),
) -> CreationMaterialResponse:
    """向创作添加素材。"""
    data = CreationMaterialCreate(
        source_type=request.source_type,
        source_id=request.source_id,
        excerpt=request.excerpt,
        sort_order=request.sort_order,
    )
    material = await service.add_material(user_id, creation_id, data)
    return CreationMaterialResponse.model_validate(material, from_attributes=True)


@router.get(
    "/{creation_id}/material",
    response_model=PaginatedResponse[CreationMaterialResponse],
)
async def list_materials(
    creation_id: UUID,
    pagination: PaginationParams = Depends(pagination_params),
    user_id: UUID = Depends(get_current_user_id),
    service: CreationService = Depends(get_creation_service),
) -> PaginatedResponse[CreationMaterialResponse]:
    """查询创作素材列表。"""
    items, has_more = await service.list_materials(
        user_id,
        creation_id,
        before=pagination.before,
        limit=pagination.limit,
    )
    return PaginatedResponse(
        items=[CreationMaterialResponse.model_validate(m, from_attributes=True) for m in items],
        has_more=has_more,
    )


@router.delete(
    "/{creation_id}/material/{material_id}",
    status_code=204,
)
async def remove_material(
    creation_id: UUID,
    material_id: UUID,
    user_id: UUID = Depends(get_current_user_id),
    service: CreationService = Depends(get_creation_service),
) -> Response:
    """从创作移除素材。"""
    await service.remove_material(user_id, creation_id, material_id)
    return Response(status_code=204)
