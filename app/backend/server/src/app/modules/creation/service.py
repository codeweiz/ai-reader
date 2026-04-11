"""创作模块服务层，编排创作和素材的业务逻辑。"""

import logging
from uuid import UUID

from app.common.service import ServiceMixin
from app.modules.creation.models import (
    Creation,
    CreationCreate,
    CreationMaterial,
    CreationMaterialCreate,
    CreationUpdate,
)
from app.modules.creation.repository import (
    CreationMaterialRepository,
    CreationRepository,
)

logger = logging.getLogger(__name__)


class CreationService(ServiceMixin):
    """创作服务，提供创作 CRUD 和素材管理能力。"""

    def __init__(
        self,
        creation_repo: CreationRepository,
        material_repo: CreationMaterialRepository,
    ) -> None:
        self._creation_repo = creation_repo
        self._material_repo = material_repo

    # -- 创作操作 --

    async def create_creation(
        self,
        user_id: UUID,
        data: CreationCreate,
    ) -> Creation:
        """创建创作草稿。

        Args:
            user_id: 当前用户 UUID
            data: 创作创建数据

        Returns:
            创建成功的创作
        """
        creation = await self._creation_repo.create(data, user_id=user_id)
        logger.info("创作创建成功: user=%s, creation=%s", user_id, creation.id)
        return creation

    async def list_creations(
        self,
        user_id: UUID,
        *,
        before: UUID | None = None,
        limit: int = 20,
    ) -> tuple[list[Creation], bool]:
        """查询用户的创作列表（游标分页）。

        Args:
            user_id: 当前用户 UUID
            before: 游标 ID
            limit: 每页数量

        Returns:
            (创作列表, 是否还有更多)
        """
        return await self._creation_repo.list_for_user(
            user_id,
            before=before,
            limit=limit,
        )

    async def get_creation(
        self,
        user_id: UUID,
        creation_id: UUID,
    ) -> Creation:
        """获取创作详情。

        Args:
            user_id: 当前用户 UUID
            creation_id: 创作 UUID

        Returns:
            创作详情

        Raises:
            NotFoundError: 创作不存在或不属于当前用户
        """
        creation = self._get_or_raise(
            await self._creation_repo.get_by_id_for_user(creation_id, user_id),
            message="创作不存在",
        )
        return creation

    async def update_creation(
        self,
        user_id: UUID,
        creation_id: UUID,
        data: CreationUpdate,
    ) -> Creation:
        """更新创作。

        Args:
            user_id: 当前用户 UUID
            creation_id: 创作 UUID
            data: 更新数据

        Returns:
            更新后的创作

        Raises:
            NotFoundError: 创作不存在或不属于当前用户
        """
        self._get_or_raise(
            await self._creation_repo.get_by_id_for_user(creation_id, user_id),
            message="创作不存在",
        )
        updated = self._get_or_raise(
            await self._creation_repo.update(creation_id, data),
            message="创作不存在",
        )
        logger.info("创作更新成功: user=%s, creation=%s", user_id, creation_id)
        return updated

    async def delete_creation(
        self,
        user_id: UUID,
        creation_id: UUID,
    ) -> None:
        """删除创作（软删除）。

        Args:
            user_id: 当前用户 UUID
            creation_id: 创作 UUID

        Raises:
            NotFoundError: 创作不存在
            AuthorizationError: 创作不属于当前用户
        """
        deleted = await self._creation_repo.soft_delete_for_user(
            creation_id,
            user_id,
        )
        if not deleted:
            from app.core.exceptions import NotFoundError

            raise NotFoundError("创作不存在")
        logger.info("创作删除成功: user=%s, creation=%s", user_id, creation_id)

    # -- 素材操作 --

    async def add_material(
        self,
        user_id: UUID,
        creation_id: UUID,
        data: CreationMaterialCreate,
    ) -> CreationMaterial:
        """向创作添加素材。

        Args:
            user_id: 当前用户 UUID
            creation_id: 创作 UUID
            data: 素材创建数据

        Returns:
            创建成功的素材

        Raises:
            NotFoundError: 创作不存在或不属于当前用户
        """
        self._get_or_raise(
            await self._creation_repo.get_by_id_for_user(creation_id, user_id),
            message="创作不存在",
        )
        material = await self._material_repo.create(
            data,
            creation_id=creation_id,
        )
        logger.info(
            "素材添加成功: user=%s, creation=%s, material=%s",
            user_id,
            creation_id,
            material.id,
        )
        return material

    async def list_materials(
        self,
        user_id: UUID,
        creation_id: UUID,
        *,
        before: UUID | None = None,
        limit: int = 50,
    ) -> tuple[list[CreationMaterial], bool]:
        """查询创作的素材列表。

        Args:
            user_id: 当前用户 UUID
            creation_id: 创作 UUID
            before: 游标 ID
            limit: 每页数量

        Returns:
            (素材列表, 是否还有更多)

        Raises:
            NotFoundError: 创作不存在或不属于当前用户
        """
        self._get_or_raise(
            await self._creation_repo.get_by_id_for_user(creation_id, user_id),
            message="创作不存在",
        )
        return await self._material_repo.list_by_creation(
            creation_id,
            before=before,
            limit=limit,
        )

    async def remove_material(
        self,
        user_id: UUID,
        creation_id: UUID,
        material_id: UUID,
    ) -> None:
        """从创作移除素材。

        Args:
            user_id: 当前用户 UUID
            creation_id: 创作 UUID
            material_id: 素材 UUID

        Raises:
            NotFoundError: 创作或素材不存在
        """
        self._get_or_raise(
            await self._creation_repo.get_by_id_for_user(creation_id, user_id),
            message="创作不存在",
        )
        deleted = await self._material_repo.delete(material_id)
        if not deleted:
            from app.core.exceptions import NotFoundError

            raise NotFoundError("素材不存在")
        logger.info(
            "素材移除成功: user=%s, creation=%s, material=%s",
            user_id,
            creation_id,
            material_id,
        )
