"""对话模块依赖注入组装。"""

from fastapi import Depends
from sqlalchemy.ext.asyncio import AsyncSession

from app.common.db import get_db
from app.modules.conversation.repository import ConversationRepository, MessageRepository
from app.modules.conversation.service import ConversationService


def get_conversation_service(
    session: AsyncSession = Depends(get_db),
) -> ConversationService:
    """组装对话服务，注入仓储依赖。"""
    conv_repo = ConversationRepository(session)
    msg_repo = MessageRepository(session)
    return ConversationService(conv_repo, msg_repo)
