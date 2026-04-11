"""知识模块服务层，编排知识关联和主题卡片的业务逻辑。"""

import logging
from uuid import UUID

from app.common.service import ServiceMixin
from app.modules.knowledge.models import (
    KnowledgeLink,
    KnowledgeLinkCreate,
    ThemeCard,
    ThemeCardCreate,
    ThemeCardItem,
    ThemeCardItemCreate,
    ThemeCardUpdate,
)
from app.modules.knowledge.repository import (
    KnowledgeLinkRepository,
    ThemeCardItemRepository,
    ThemeCardRepository,
)

logger = logging.getLogger(__name__)


class KnowledgeService(ServiceMixin):
    """知识服务，提供知识关联管理和主题卡片管理能力。"""

    def __init__(
        self,
        link_repo: KnowledgeLinkRepository,
        card_repo: ThemeCardRepository,
        item_repo: ThemeCardItemRepository,
    ) -> None:
        self._link_repo = link_repo
        self._card_repo = card_repo
        self._item_repo = item_repo

    # -- 知识关联操作 --

    async def create_link(
        self,
        user_id: UUID,
        data: KnowledgeLinkCreate,
    ) -> KnowledgeLink:
        """创建知识关联。

        Args:
            user_id: 当前用户 UUID
            data: 关联创建数据

        Returns:
            创建成功的知识关联
        """
        link = await self._link_repo.create(data, user_id=user_id)
        logger.info("知识关联创建成功: user=%s, link=%s", user_id, link.id)
        return link

    async def list_links(
        self,
        user_id: UUID,
        *,
        before: UUID | None = None,
        limit: int = 20,
    ) -> tuple[list[KnowledgeLink], bool]:
        """查询用户的知识关联列表（游标分页）。

        Args:
            user_id: 当前用户 UUID
            before: 游标 ID
            limit: 每页数量

        Returns:
            (关联列表, 是否还有更多)
        """
        return await self._link_repo.list_for_user(
            user_id,
            before=before,
            limit=limit,
        )

    async def delete_link(
        self,
        user_id: UUID,
        link_id: UUID,
    ) -> None:
        """删除知识关联（硬删除）。

        Args:
            user_id: 当前用户 UUID
            link_id: 关联 UUID

        Raises:
            NotFoundError: 关联不存在
            AuthorizationError: 关联不属于当前用户
        """
        link = await self._link_repo.get_by_id(link_id)
        if link is None:
            from app.core.exceptions import NotFoundError

            raise NotFoundError("知识关联不存在")
        self._verify_owner(link.user_id, user_id, message="无权操作此知识关联")
        await self._link_repo.delete(link_id)
        logger.info("知识关联删除成功: user=%s, link=%s", user_id, link_id)

    # -- 主题卡片操作 --

    async def create_card(
        self,
        user_id: UUID,
        data: ThemeCardCreate,
    ) -> ThemeCard:
        """创建主题卡片。

        Args:
            user_id: 当前用户 UUID
            data: 卡片创建数据

        Returns:
            创建成功的主题卡片
        """
        card = await self._card_repo.create(data, user_id=user_id)
        logger.info("主题卡片创建成功: user=%s, card=%s", user_id, card.id)
        return card

    async def list_cards(
        self,
        user_id: UUID,
        *,
        before: UUID | None = None,
        limit: int = 20,
    ) -> tuple[list[ThemeCard], bool]:
        """查询用户的主题卡片列表（游标分页）。

        Args:
            user_id: 当前用户 UUID
            before: 游标 ID
            limit: 每页数量

        Returns:
            (卡片列表, 是否还有更多)
        """
        return await self._card_repo.list_for_user(
            user_id,
            before=before,
            limit=limit,
        )

    async def get_card(
        self,
        user_id: UUID,
        card_id: UUID,
    ) -> ThemeCard:
        """获取主题卡片详情。

        Args:
            user_id: 当前用户 UUID
            card_id: 卡片 UUID

        Returns:
            卡片详情

        Raises:
            NotFoundError: 卡片不存在或不属于当前用户
        """
        card = self._get_or_raise(
            await self._card_repo.get_by_id_for_user(card_id, user_id),
            message="主题卡片不存在",
        )
        return card

    async def update_card(
        self,
        user_id: UUID,
        card_id: UUID,
        data: ThemeCardUpdate,
    ) -> ThemeCard:
        """更新主题卡片。

        Args:
            user_id: 当前用户 UUID
            card_id: 卡片 UUID
            data: 更新数据

        Returns:
            更新后的主题卡片

        Raises:
            NotFoundError: 卡片不存在或不属于当前用户
        """
        self._get_or_raise(
            await self._card_repo.get_by_id_for_user(card_id, user_id),
            message="主题卡片不存在",
        )
        updated = self._get_or_raise(
            await self._card_repo.update(card_id, data),
            message="主题卡片不存在",
        )
        logger.info("主题卡片更新成功: user=%s, card=%s", user_id, card_id)
        return updated

    # -- 主题卡片条目操作 --

    async def add_card_item(
        self,
        user_id: UUID,
        card_id: UUID,
        data: ThemeCardItemCreate,
    ) -> ThemeCardItem:
        """向主题卡片添加条目。

        Args:
            user_id: 当前用户 UUID
            card_id: 卡片 UUID
            data: 条目创建数据

        Returns:
            创建成功的条目

        Raises:
            NotFoundError: 卡片不存在或不属于当前用户
        """
        self._get_or_raise(
            await self._card_repo.get_by_id_for_user(card_id, user_id),
            message="主题卡片不存在",
        )
        item = await self._item_repo.create(data, theme_card_id=card_id)
        logger.info("卡片条目添加成功: user=%s, card=%s, item=%s", user_id, card_id, item.id)
        return item

    async def list_card_items(
        self,
        user_id: UUID,
        card_id: UUID,
        *,
        before: UUID | None = None,
        limit: int = 50,
    ) -> tuple[list[ThemeCardItem], bool]:
        """查询主题卡片的条目列表。

        Args:
            user_id: 当前用户 UUID
            card_id: 卡片 UUID
            before: 游标 ID
            limit: 每页数量

        Returns:
            (条目列表, 是否还有更多)

        Raises:
            NotFoundError: 卡片不存在或不属于当前用户
        """
        self._get_or_raise(
            await self._card_repo.get_by_id_for_user(card_id, user_id),
            message="主题卡片不存在",
        )
        return await self._item_repo.list_by_card(
            card_id,
            before=before,
            limit=limit,
        )

    async def remove_card_item(
        self,
        user_id: UUID,
        card_id: UUID,
        item_id: UUID,
    ) -> None:
        """从主题卡片移除条目。

        Args:
            user_id: 当前用户 UUID
            card_id: 卡片 UUID
            item_id: 条目 UUID

        Raises:
            NotFoundError: 卡片或条目不存在
        """
        self._get_or_raise(
            await self._card_repo.get_by_id_for_user(card_id, user_id),
            message="主题卡片不存在",
        )
        deleted = await self._item_repo.delete(item_id)
        if not deleted:
            from app.core.exceptions import NotFoundError

            raise NotFoundError("卡片条目不存在")
        logger.info(
            "卡片条目移除成功: user=%s, card=%s, item=%s",
            user_id,
            card_id,
            item_id,
        )
