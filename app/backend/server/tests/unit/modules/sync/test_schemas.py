"""同步模块 Schema 验证测试。"""

from datetime import datetime, timezone

from app.modules.sync.schemas import (
    SyncChangeItem,
    SyncPullRequest,
    SyncPushRequest,
)


class TestSyncChangeItem:
    """验证同步变更项 Schema。"""

    def test_valid_item(self) -> None:
        """合法变更项应通过验证。"""
        item = SyncChangeItem(
            entity_type="book",
            entity_id="book-001",
            action="create",
            data={"title": "测试书籍"},
            client_timestamp=datetime.now(tz=timezone.utc),
        )
        assert item.entity_type == "book"
        assert item.action == "create"


class TestSyncPushRequest:
    """验证同步推送请求 Schema。"""

    def test_empty_items(self) -> None:
        """空变更列表应通过验证。"""
        req = SyncPushRequest(device_id="device-001", items=[])
        assert req.device_id == "device-001"
        assert len(req.items) == 0

    def test_with_items(self) -> None:
        """包含变更项时应正确解析。"""
        req = SyncPushRequest(
            device_id="device-001",
            items=[
                SyncChangeItem(
                    entity_type="book",
                    entity_id="book-001",
                    action="create",
                    data={"title": "测试书籍"},
                    client_timestamp=datetime.now(tz=timezone.utc),
                ),
            ],
        )
        assert len(req.items) == 1
        assert req.items[0].entity_type == "book"


class TestSyncPullRequest:
    """验证同步拉取请求 Schema。"""

    def test_valid_request(self) -> None:
        """合法请求应通过验证。"""
        now = datetime.now(tz=timezone.utc)
        req = SyncPullRequest(device_id="device-001", since=now)
        assert req.device_id == "device-001"
        assert req.since == now
