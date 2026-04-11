"""通用服务层 Mixin，提供资源存在性检查和所有权校验。"""

from typing import TypeVar
from uuid import UUID

from app.core.exceptions import AuthorizationError, NotFoundError

T = TypeVar("T")


class ServiceMixin:
    """服务层工具 Mixin，提供通用校验方法。

    业务 Service 通过混入此类获得 _get_or_raise 和 _verify_owner 方法。
    """

    @staticmethod
    def _get_or_raise(item: T | None, *, message: str = "资源不存在") -> T:
        """校验资源是否存在，不存在时抛出 NotFoundError。

        Args:
            item: 待校验的对象（通常来自仓储查询结果）
            message: 不存在时的错误消息

        Returns:
            原始对象（非 None）

        Raises:
            NotFoundError: item 为 None 时抛出
        """
        if item is None:
            raise NotFoundError(message)
        return item

    @staticmethod
    def _verify_owner(
        entity_owner_id: UUID,
        current_user_id: UUID,
        *,
        message: str = "无权操作此资源",
    ) -> None:
        """校验资源所有权，不匹配时抛出 AuthorizationError。

        Args:
            entity_owner_id: 资源所有者 ID
            current_user_id: 当前用户 ID
            message: 权限不足时的错误消息

        Raises:
            AuthorizationError: 所有权不匹配时抛出
        """
        if entity_owner_id != current_user_id:
            raise AuthorizationError(message)
