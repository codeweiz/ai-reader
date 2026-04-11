"""领域事件总线，支持模块间松耦合的事件发布与订阅。"""

import logging
from collections.abc import Callable, Coroutine
from dataclasses import dataclass
from typing import Any

logger = logging.getLogger(__name__)

EventHandler = Callable[["DomainEvent"], Coroutine[Any, Any, None]]


@dataclass(frozen=True)
class DomainEvent:
    """领域事件基类，所有业务事件应继承此类。

    frozen=True 保证事件不可变，确保事件在传播过程中不会被篡改。
    """

    pass


class EventBus:
    """进程内事件总线，支持事件订阅和发布。

    同一事件类型可以注册多个处理器，按注册顺序执行。
    处理器异常会被记录日志并重新抛出。
    """

    def __init__(self) -> None:
        self._handlers: dict[type[DomainEvent], list[EventHandler]] = {}

    def subscribe(
        self,
        event_type: type[DomainEvent],
        handler: EventHandler,
    ) -> None:
        """注册事件处理器。

        Args:
            event_type: 要监听的事件类型
            handler: 异步处理函数
        """
        if event_type not in self._handlers:
            self._handlers[event_type] = []
        self._handlers[event_type].append(handler)

    async def publish(self, event: DomainEvent) -> None:
        """发布事件，顺序执行所有已注册的处理器。

        Args:
            event: 领域事件实例

        Raises:
            Exception: 处理器执行失败时，记录日志后原样抛出
        """
        handlers = self._handlers.get(type(event), [])
        for handler in handlers:
            try:
                await handler(event)
            except Exception:
                logger.exception(
                    "事件处理失败: event=%s, handler=%s",
                    type(event).__name__,
                    handler.__name__,
                )
                raise


# 全局事件总线单例
_event_bus: EventBus | None = None


def get_event_bus() -> EventBus:
    """获取全局事件总线单例（惰性初始化）。"""
    global _event_bus
    if _event_bus is None:
        _event_bus = EventBus()
    return _event_bus


def reset_event_bus() -> None:
    """重置全局事件总线，用于测试场景清理状态。"""
    global _event_bus
    _event_bus = None
