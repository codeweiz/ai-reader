"""路由层辅助工具：分页参数提取等。"""

from dataclasses import dataclass
from typing import Annotated
from uuid import UUID

from fastapi import Query


@dataclass
class PaginationParams:
    """游标分页参数。

    Attributes:
        before: 游标 ID，返回此条目之前的记录
        limit: 每页数量，默认 20
    """

    before: UUID | None
    limit: int


def pagination_params(
    before: Annotated[
        UUID | None,
        Query(description="游标 ID，返回此条目之前的记录"),
    ] = None,
    limit: Annotated[
        int,
        Query(ge=1, le=100, description="每页数量"),
    ] = 20,
) -> PaginationParams:
    """FastAPI 依赖：提取并校验游标分页参数。"""
    return PaginationParams(before=before, limit=limit)
