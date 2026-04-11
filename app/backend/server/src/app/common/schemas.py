"""通用 Pydantic 基类与分页响应包装。"""

from typing import Generic, TypeVar

from pydantic import BaseModel

T = TypeVar("T")


class AppModel(BaseModel):
    """应用 Pydantic 基类，支持从 ORM 实体属性转换。

    所有领域模型（models.py）应继承此类。
    """

    model_config = {"from_attributes": True}


class PaginatedResponse(BaseModel, Generic[T]):
    """泛型游标分页响应包装。

    Attributes:
        items: 当前页数据列表
        has_more: 是否还有更多数据
    """

    items: list[T]
    has_more: bool
