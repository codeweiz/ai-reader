"""对话模块服务层，编排对话和消息的业务逻辑。"""

import logging
from uuid import UUID

from app.common.service import ServiceMixin
from app.modules.conversation.models import (
    Conversation,
    ConversationCreate,
    ConversationUpdate,
    Message,
    MessageCreate,
)
from app.modules.conversation.repository import (
    ConversationRepository,
    MessageRepository,
)

logger = logging.getLogger(__name__)


class ConversationService(ServiceMixin):
    """对话服务，提供对话 CRUD 和消息管理能力。"""

    def __init__(
        self,
        conv_repo: ConversationRepository,
        msg_repo: MessageRepository,
    ) -> None:
        self._conv_repo = conv_repo
        self._msg_repo = msg_repo

    # -- 对话操作 --

    async def create_conversation(
        self,
        user_id: UUID,
        data: ConversationCreate,
    ) -> Conversation:
        """创建对话。

        Args:
            user_id: 当前用户 UUID
            data: 对话创建数据

        Returns:
            创建成功的对话
        """
        conv = await self._conv_repo.create(data, user_id=user_id)
        logger.info("对话创建成功: user=%s, conv=%s", user_id, conv.id)
        return conv

    async def list_conversations(
        self,
        user_id: UUID,
        *,
        before: UUID | None = None,
        limit: int = 20,
    ) -> tuple[list[Conversation], bool]:
        """查询用户的对话列表（游标分页）。

        Args:
            user_id: 当前用户 UUID
            before: 游标 ID
            limit: 每页数量

        Returns:
            (对话列表, 是否还有更多)
        """
        return await self._conv_repo.list_for_user(
            user_id,
            before=before,
            limit=limit,
        )

    async def get_conversation(
        self,
        user_id: UUID,
        conv_id: UUID,
    ) -> Conversation:
        """获取对话详情。

        Args:
            user_id: 当前用户 UUID
            conv_id: 对话 UUID

        Returns:
            对话详情

        Raises:
            NotFoundError: 对话不存在或不属于当前用户
        """
        conv = self._get_or_raise(
            await self._conv_repo.get_by_id_for_user(conv_id, user_id),
            message="对话不存在",
        )
        return conv

    async def update_conversation(
        self,
        user_id: UUID,
        conv_id: UUID,
        data: ConversationUpdate,
    ) -> Conversation:
        """更新对话标题。

        Args:
            user_id: 当前用户 UUID
            conv_id: 对话 UUID
            data: 更新数据

        Returns:
            更新后的对话

        Raises:
            NotFoundError: 对话不存在或不属于当前用户
        """
        self._get_or_raise(
            await self._conv_repo.get_by_id_for_user(conv_id, user_id),
            message="对话不存在",
        )
        updated = self._get_or_raise(
            await self._conv_repo.update(conv_id, data),
            message="对话不存在",
        )
        logger.info("对话更新成功: user=%s, conv=%s", user_id, conv_id)
        return updated

    # -- 消息操作 --

    async def send_message(
        self,
        user_id: UUID,
        conv_id: UUID,
        data: MessageCreate,
    ) -> Message:
        """向对话发送消息。

        Args:
            user_id: 当前用户 UUID
            conv_id: 对话 UUID
            data: 消息创建数据

        Returns:
            创建成功的消息

        Raises:
            NotFoundError: 对话不存在或不属于当前用户
        """
        self._get_or_raise(
            await self._conv_repo.get_by_id_for_user(conv_id, user_id),
            message="对话不存在",
        )
        msg = await self._msg_repo.create(data, conversation_id=conv_id)
        logger.info("消息发送成功: user=%s, conv=%s, msg=%s", user_id, conv_id, msg.id)
        return msg

    async def list_messages(
        self,
        user_id: UUID,
        conv_id: UUID,
        *,
        before: UUID | None = None,
        limit: int = 20,
    ) -> tuple[list[Message], bool]:
        """查询对话的消息历史（游标分页）。

        Args:
            user_id: 当前用户 UUID
            conv_id: 对话 UUID
            before: 游标 ID
            limit: 每页数量

        Returns:
            (消息列表, 是否还有更多)

        Raises:
            NotFoundError: 对话不存在或不属于当前用户
        """
        self._get_or_raise(
            await self._conv_repo.get_by_id_for_user(conv_id, user_id),
            message="对话不存在",
        )
        return await self._msg_repo.list_by_conversation(
            conv_id,
            before=before,
            limit=limit,
        )
