"""领域事件总线测试：订阅、发布、异常传播、单例重置。"""

from dataclasses import dataclass

import pytest

from app.common.events import (
    DomainEvent,
    EventBus,
    get_event_bus,
    reset_event_bus,
)


@dataclass(frozen=True)
class _BookImported(DomainEvent):
    """测试用事件：书籍导入完成。"""

    book_id: str
    title: str


@dataclass(frozen=True)
class _NoteCreated(DomainEvent):
    """测试用事件：笔记创建。"""

    note_id: str


class TestEventBus:
    """验证 EventBus 的订阅与发布行为。"""

    async def test_subscribe_and_publish(self) -> None:
        """订阅后发布事件应触发处理器。"""
        bus = EventBus()
        received: list[_BookImported] = []

        async def handler(event: DomainEvent) -> None:
            assert isinstance(event, _BookImported)
            received.append(event)

        bus.subscribe(_BookImported, handler)
        event = _BookImported(book_id="b1", title="测试书")
        await bus.publish(event)

        assert len(received) == 1
        assert received[0].book_id == "b1"
        assert received[0].title == "测试书"

    async def test_multiple_handlers(self) -> None:
        """同一事件类型的多个处理器应按注册顺序依次执行。"""
        bus = EventBus()
        call_order: list[str] = []

        async def handler_a(event: DomainEvent) -> None:
            call_order.append("a")

        async def handler_b(event: DomainEvent) -> None:
            call_order.append("b")

        bus.subscribe(_BookImported, handler_a)
        bus.subscribe(_BookImported, handler_b)
        await bus.publish(_BookImported(book_id="b1", title="多处理器"))

        assert call_order == ["a", "b"]

    async def test_no_handler_does_not_error(self) -> None:
        """发布无订阅者的事件不应报错。"""
        bus = EventBus()
        await bus.publish(_NoteCreated(note_id="n1"))

    async def test_different_event_types_isolated(self) -> None:
        """不同事件类型的处理器应相互隔离。"""
        bus = EventBus()
        book_received: list[DomainEvent] = []
        note_received: list[DomainEvent] = []

        async def book_handler(event: DomainEvent) -> None:
            book_received.append(event)

        async def note_handler(event: DomainEvent) -> None:
            note_received.append(event)

        bus.subscribe(_BookImported, book_handler)
        bus.subscribe(_NoteCreated, note_handler)

        await bus.publish(_BookImported(book_id="b1", title="书"))
        await bus.publish(_NoteCreated(note_id="n1"))

        assert len(book_received) == 1
        assert len(note_received) == 1

    async def test_handler_exception_propagates(self) -> None:
        """处理器抛出异常时应向上传播。"""
        bus = EventBus()

        async def failing_handler(event: DomainEvent) -> None:
            raise ValueError("处理失败")

        bus.subscribe(_BookImported, failing_handler)

        with pytest.raises(ValueError, match="处理失败"):
            await bus.publish(_BookImported(book_id="b1", title="异常测试"))

    async def test_handler_exception_stops_subsequent_handlers(self) -> None:
        """第一个处理器异常应阻止后续处理器执行。"""
        bus = EventBus()
        second_called = False

        async def failing_handler(event: DomainEvent) -> None:
            raise RuntimeError("中断")

        async def second_handler(event: DomainEvent) -> None:
            nonlocal second_called
            second_called = True

        bus.subscribe(_BookImported, failing_handler)
        bus.subscribe(_BookImported, second_handler)

        with pytest.raises(RuntimeError):
            await bus.publish(_BookImported(book_id="b1", title="中断测试"))

        assert second_called is False


class TestDomainEvent:
    """验证 DomainEvent 不可变性。"""

    def test_frozen_event(self) -> None:
        """frozen=True 的事件应不可修改。"""
        event = _BookImported(book_id="b1", title="不可变")
        with pytest.raises(AttributeError):
            event.book_id = "b2"  # type: ignore[misc]


class TestEventBusSingleton:
    """验证全局事件总线单例和重置行为。"""

    def test_get_event_bus_returns_same_instance(self) -> None:
        """get_event_bus 应返回同一实例。"""
        reset_event_bus()
        bus1 = get_event_bus()
        bus2 = get_event_bus()
        assert bus1 is bus2

    def test_reset_event_bus_creates_new_instance(self) -> None:
        """reset_event_bus 后应创建新实例。"""
        bus1 = get_event_bus()
        reset_event_bus()
        bus2 = get_event_bus()
        assert bus1 is not bus2
