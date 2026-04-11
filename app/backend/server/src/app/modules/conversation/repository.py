"""对话模块仓储层，提供对话和消息的数据持久化操作。"""

import logging
from uuid import UUID

from sqlalchemy import select

from app.common.repository import (
    BaseRepository,
    OwnedRepositoryMixin,
    UpdatableRepository,
)
from app.modules.conversation.entity import ConversationEntity
from app.modules.conversation.entity_message import MessageEntity
from app.modules.conversation.models import (
    Conversation,
    ConversationCreate,
    ConversationUpdate,
    Message,
    MessageCreate,
)

logger = logging.getLogger(__name__)


class ConversationRepository(
    UpdatableRepository[
        ConversationEntity,
        Conversation,
        ConversationCreate,
        ConversationUpdate,
    ],
    OwnedRepositoryMixin[ConversationEntity, Conversation],
):
    """对话仓储，支持更新和所有权过滤。"""

    entity_class = ConversationEntity
    model_class = Conversation


class MessageRepository(
    BaseRepository[MessageEntity, Message, MessageCreate],
):
    """消息仓储，仅支持创建和查询（append-only）。"""

    entity_class = MessageEntity
    model_class = Message

    async def list_by_conversation(
        self,
        conversation_id: UUID,
        *,
        before: UUID | None = None,
        limit: int = 20,
    ) -> tuple[list[Message], bool]:
        """按对话查询消息列表（游标分页）。

        Args:
            conversation_id: 对话 UUID
            before: 游标 ID
            limit: 每页数量

        Returns:
            (消息列表, 是否还有更多)
        """
        stmt = self._base_query().where(
            self.entity_class.conversation_id == conversation_id,
        )

        if before is not None:
            cursor_stmt = select(self.entity_class.created_at).where(
                self.entity_class.id == before,
            )
            result = await self._session.execute(cursor_stmt)
            cursor_created_at = result.scalar_one_or_none()
            if cursor_created_at is not None:
                stmt = stmt.where(
                    self.entity_class.created_at < cursor_created_at,
                )

        stmt = stmt.order_by(self.entity_class.created_at.desc())
        stmt = stmt.limit(limit + 1)

        result = await self._session.execute(stmt)
        entities = list(result.scalars().all())

        has_more = len(entities) > limit
        return self._to_models(entities[:limit]), has_more
