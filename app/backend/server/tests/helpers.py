"""测试辅助工具函数。"""

import uuid
from datetime import datetime, timezone
from typing import Any


def make_uuid() -> uuid.UUID:
    """生成一个随机 UUID，用于测试数据。"""
    return uuid.uuid4()


def make_entity_dict(**overrides: Any) -> dict[str, Any]:
    """生成 BookEntity 的默认字段字典，可通过 overrides 覆盖。

    默认值提供一个有效的书籍实体所需的最小字段集。
    """
    defaults: dict[str, Any] = {
        "id": make_uuid(),
        "title": "测试书籍",
        "author": "测试作者",
        "format": "epub",
        "total_chapters": 10,
        "file_size": 1024,
        "ai_index_status": "pending",
        "owner_id": make_uuid(),
    }
    defaults.update(overrides)
    return defaults
