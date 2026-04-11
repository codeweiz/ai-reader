"""知识模块服务层测试，使用真实数据库验证 KnowledgeService 的业务逻辑。"""

import uuid

import pytest
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.exceptions import AuthorizationError, NotFoundError
from app.modules.knowledge.entity import KnowledgeLinkEntity
from app.modules.knowledge.entity_theme_card import ThemeCardEntity
from app.modules.knowledge.entity_theme_card_item import ThemeCardItemEntity
from app.modules.knowledge.models import (
    KnowledgeLinkCreate,
    ThemeCardCreate,
    ThemeCardItemCreate,
    ThemeCardUpdate,
)
from app.modules.knowledge.repository import (
    KnowledgeLinkRepository,
    ThemeCardItemRepository,
    ThemeCardRepository,
)
from app.modules.knowledge.service import KnowledgeService
from tests.helpers import make_uuid

# -- 辅助函数 --


def _make_service(session: AsyncSession) -> KnowledgeService:
    """创建 KnowledgeService 实例。"""
    link_repo = KnowledgeLinkRepository(session)
    card_repo = ThemeCardRepository(session)
    item_repo = ThemeCardItemRepository(session)
    return KnowledgeService(link_repo, card_repo, item_repo)


async def _insert_link(
    session: AsyncSession,
    *,
    user_id: uuid.UUID,
    relationship_type: str = "similar",
) -> KnowledgeLinkEntity:
    """直接向数据库插入知识关联实体。"""
    entity = KnowledgeLinkEntity(
        id=make_uuid(),
        user_id=user_id,
        source_type="note",
        source_id=make_uuid(),
        target_type="note",
        target_id=make_uuid(),
        relationship_type=relationship_type,
    )
    session.add(entity)
    await session.flush()
    return entity


async def _insert_card(
    session: AsyncSession,
    *,
    user_id: uuid.UUID,
    title: str = "测试卡片",
) -> ThemeCardEntity:
    """直接向数据库插入主题卡片实体。"""
    entity = ThemeCardEntity(
        id=make_uuid(),
        user_id=user_id,
        title=title,
        item_count=0,
    )
    session.add(entity)
    await session.flush()
    return entity


async def _insert_card_item(
    session: AsyncSession,
    *,
    theme_card_id: uuid.UUID,
    sort_order: int = 0,
) -> ThemeCardItemEntity:
    """直接向数据库插入卡片条目实体。"""
    entity = ThemeCardItemEntity(
        id=make_uuid(),
        theme_card_id=theme_card_id,
        source_type="note",
        source_id=make_uuid(),
        sort_order=sort_order,
    )
    session.add(entity)
    await session.flush()
    return entity


# -- 知识关联服务测试 --


class TestKnowledgeServiceLink:
    """验证 KnowledgeService 的知识关联业务逻辑。"""

    async def test_create_link(self, async_session: AsyncSession) -> None:
        """create_link 应创建并返回知识关联。"""
        service = _make_service(async_session)
        user_id = make_uuid()
        data = KnowledgeLinkCreate(
            source_type="note",
            source_id=make_uuid(),
            target_type="book",
            target_id=make_uuid(),
            relationship_type="references",
        )
        result = await service.create_link(user_id, data)

        assert result.relationship_type == "references"
        assert result.user_id == user_id

    async def test_list_links(self, async_session: AsyncSession) -> None:
        """list_links 应返回用户的关联列表。"""
        user_id = make_uuid()
        await _insert_link(async_session, user_id=user_id)
        await _insert_link(async_session, user_id=user_id)
        await _insert_link(async_session, user_id=make_uuid())

        service = _make_service(async_session)
        items, _ = await service.list_links(user_id, limit=100)

        assert len(items) == 2
        assert all(item.user_id == user_id for item in items)

    async def test_delete_link(self, async_session: AsyncSession) -> None:
        """delete_link 应删除关联。"""
        user_id = make_uuid()
        entity = await _insert_link(async_session, user_id=user_id)

        service = _make_service(async_session)
        await service.delete_link(user_id, entity.id)

        # 删除后 list 不应包含
        items, _ = await service.list_links(user_id, limit=100)
        assert not any(item.id == entity.id for item in items)

    async def test_delete_link_not_found_raises(
        self,
        async_session: AsyncSession,
    ) -> None:
        """delete_link 删除不存在的关联应抛出 NotFoundError。"""
        service = _make_service(async_session)
        with pytest.raises(NotFoundError):
            await service.delete_link(make_uuid(), make_uuid())

    async def test_delete_link_wrong_user_raises(
        self,
        async_session: AsyncSession,
    ) -> None:
        """delete_link 删除他人的关联应抛出 AuthorizationError。"""
        entity = await _insert_link(async_session, user_id=make_uuid())

        service = _make_service(async_session)
        with pytest.raises(AuthorizationError):
            await service.delete_link(make_uuid(), entity.id)


# -- 主题卡片服务测试 --


class TestKnowledgeServiceCard:
    """验证 KnowledgeService 的主题卡片业务逻辑。"""

    async def test_create_card(self, async_session: AsyncSession) -> None:
        """create_card 应创建并返回卡片。"""
        service = _make_service(async_session)
        user_id = make_uuid()
        data = ThemeCardCreate(title="新卡片", topic="技术")

        result = await service.create_card(user_id, data)

        assert result.title == "新卡片"
        assert result.topic == "技术"
        assert result.user_id == user_id

    async def test_get_card_existing(self, async_session: AsyncSession) -> None:
        """get_card 应返回存在的卡片。"""
        user_id = make_uuid()
        entity = await _insert_card(async_session, user_id=user_id, title="可查卡片")

        service = _make_service(async_session)
        result = await service.get_card(user_id, entity.id)

        assert result.id == entity.id
        assert result.title == "可查卡片"

    async def test_get_card_not_found_raises(
        self,
        async_session: AsyncSession,
    ) -> None:
        """get_card 查询不存在的卡片应抛出 NotFoundError。"""
        service = _make_service(async_session)
        with pytest.raises(NotFoundError):
            await service.get_card(make_uuid(), make_uuid())

    async def test_get_card_wrong_user_raises(
        self,
        async_session: AsyncSession,
    ) -> None:
        """get_card 查询他人的卡片应抛出 NotFoundError。"""
        entity = await _insert_card(async_session, user_id=make_uuid())
        service = _make_service(async_session)

        with pytest.raises(NotFoundError):
            await service.get_card(make_uuid(), entity.id)

    async def test_list_cards(self, async_session: AsyncSession) -> None:
        """list_cards 应返回用户的卡片列表。"""
        user_id = make_uuid()
        await _insert_card(async_session, user_id=user_id, title="卡片1")
        await _insert_card(async_session, user_id=user_id, title="卡片2")

        service = _make_service(async_session)
        items, _ = await service.list_cards(user_id, limit=100)

        assert len(items) == 2
        assert all(item.user_id == user_id for item in items)

    async def test_update_card(self, async_session: AsyncSession) -> None:
        """update_card 应更新卡片字段。"""
        user_id = make_uuid()
        entity = await _insert_card(
            async_session,
            user_id=user_id,
            title="原标题",
        )

        service = _make_service(async_session)
        result = await service.update_card(
            user_id,
            entity.id,
            ThemeCardUpdate(title="新标题"),
        )

        assert result.title == "新标题"

    async def test_update_card_not_found_raises(
        self,
        async_session: AsyncSession,
    ) -> None:
        """update_card 更新不存在的卡片应抛出 NotFoundError。"""
        service = _make_service(async_session)
        with pytest.raises(NotFoundError):
            await service.update_card(
                make_uuid(),
                make_uuid(),
                ThemeCardUpdate(title="无效"),
            )

    async def test_update_card_wrong_user_raises(
        self,
        async_session: AsyncSession,
    ) -> None:
        """update_card 更新他人的卡片应抛出 NotFoundError。"""
        entity = await _insert_card(async_session, user_id=make_uuid())
        service = _make_service(async_session)

        with pytest.raises(NotFoundError):
            await service.update_card(
                make_uuid(),
                entity.id,
                ThemeCardUpdate(title="无权"),
            )


# -- 主题卡片条目服务测试 --


class TestKnowledgeServiceCardItem:
    """验证 KnowledgeService 的卡片条目业务逻辑。"""

    async def test_add_card_item(self, async_session: AsyncSession) -> None:
        """add_card_item 应创建并返回条目。"""
        user_id = make_uuid()
        card = await _insert_card(async_session, user_id=user_id)

        service = _make_service(async_session)
        data = ThemeCardItemCreate(
            source_type="note",
            source_id=make_uuid(),
            sort_order=1,
        )
        result = await service.add_card_item(user_id, card.id, data)

        assert result.source_type == "note"
        assert result.sort_order == 1
        assert result.theme_card_id == card.id

    async def test_add_card_item_card_not_found_raises(
        self,
        async_session: AsyncSession,
    ) -> None:
        """add_card_item 向不存在的卡片添加条目应抛出 NotFoundError。"""
        service = _make_service(async_session)
        with pytest.raises(NotFoundError):
            await service.add_card_item(
                make_uuid(),
                make_uuid(),
                ThemeCardItemCreate(source_type="note", source_id=make_uuid()),
            )

    async def test_list_card_items(self, async_session: AsyncSession) -> None:
        """list_card_items 应返回卡片的条目列表。"""
        user_id = make_uuid()
        card = await _insert_card(async_session, user_id=user_id)
        await _insert_card_item(async_session, theme_card_id=card.id)
        await _insert_card_item(async_session, theme_card_id=card.id)

        service = _make_service(async_session)
        items, _ = await service.list_card_items(user_id, card.id, limit=100)

        assert len(items) == 2
        assert all(item.theme_card_id == card.id for item in items)

    async def test_list_card_items_card_not_found_raises(
        self,
        async_session: AsyncSession,
    ) -> None:
        """list_card_items 查询不存在的卡片条目应抛出 NotFoundError。"""
        service = _make_service(async_session)
        with pytest.raises(NotFoundError):
            await service.list_card_items(make_uuid(), make_uuid(), limit=10)

    async def test_remove_card_item(self, async_session: AsyncSession) -> None:
        """remove_card_item 应移除条目。"""
        user_id = make_uuid()
        card = await _insert_card(async_session, user_id=user_id)
        item = await _insert_card_item(async_session, theme_card_id=card.id)

        service = _make_service(async_session)
        await service.remove_card_item(user_id, card.id, item.id)

        items, _ = await service.list_card_items(user_id, card.id, limit=100)
        assert not any(i.id == item.id for i in items)

    async def test_remove_card_item_not_found_raises(
        self,
        async_session: AsyncSession,
    ) -> None:
        """remove_card_item 移除不存在的条目应抛出 NotFoundError。"""
        user_id = make_uuid()
        card = await _insert_card(async_session, user_id=user_id)

        service = _make_service(async_session)
        with pytest.raises(NotFoundError):
            await service.remove_card_item(user_id, card.id, make_uuid())

    async def test_remove_card_item_card_not_found_raises(
        self,
        async_session: AsyncSession,
    ) -> None:
        """remove_card_item 从不存在的卡片移除条目应抛出 NotFoundError。"""
        service = _make_service(async_session)
        with pytest.raises(NotFoundError):
            await service.remove_card_item(make_uuid(), make_uuid(), make_uuid())
