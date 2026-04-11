"""知识模块依赖注入组装。"""

from fastapi import Depends
from sqlalchemy.ext.asyncio import AsyncSession

from app.common.db import get_db
from app.modules.knowledge.repository import (
    KnowledgeLinkRepository,
    ThemeCardItemRepository,
    ThemeCardRepository,
)
from app.modules.knowledge.service import KnowledgeService


def get_knowledge_service(
    session: AsyncSession = Depends(get_db),
) -> KnowledgeService:
    """组装知识服务，注入仓储依赖。"""
    link_repo = KnowledgeLinkRepository(session)
    card_repo = ThemeCardRepository(session)
    item_repo = ThemeCardItemRepository(session)
    return KnowledgeService(link_repo, card_repo, item_repo)
