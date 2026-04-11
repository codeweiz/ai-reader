"""通用 Pydantic 基类和分页响应测试。"""

from uuid import UUID, uuid4

from app.common.schemas import AppModel, PaginatedResponse


class _SampleModel(AppModel):
    """测试用领域模型。"""

    id: UUID
    name: str


class _FakeEntity:
    """模拟 ORM 实体（含属性访问），验证 from_attributes 转换。"""

    def __init__(self, id: UUID, name: str) -> None:
        self.id = id
        self.name = name


class TestAppModel:
    """验证 AppModel 基类配置。"""

    def test_from_attributes_enabled(self) -> None:
        """from_attributes 应为 True，支持从 ORM 实体转换。"""
        assert AppModel.model_config.get("from_attributes") is True

    def test_model_validate_from_entity(self) -> None:
        """应能通过 model_validate 从带属性的对象创建模型。"""
        uid = uuid4()
        entity = _FakeEntity(id=uid, name="测试")
        model = _SampleModel.model_validate(entity)
        assert model.id == uid
        assert model.name == "测试"

    def test_model_validate_from_dict(self) -> None:
        """应能通过 model_validate 从字典创建模型。"""
        uid = uuid4()
        model = _SampleModel.model_validate({"id": uid, "name": "字典"})
        assert model.id == uid
        assert model.name == "字典"


class TestPaginatedResponse:
    """验证 PaginatedResponse 泛型分页响应。"""

    def test_paginated_response_with_items(self) -> None:
        """应正确包装数据列表和 has_more 标志。"""
        items = [{"id": str(uuid4()), "name": f"书籍{i}"} for i in range(3)]
        resp = PaginatedResponse[dict](items=items, has_more=True)
        assert len(resp.items) == 3
        assert resp.has_more is True

    def test_paginated_response_empty(self) -> None:
        """空列表时 has_more 应为 False。"""
        resp = PaginatedResponse[str](items=[], has_more=False)
        assert len(resp.items) == 0
        assert resp.has_more is False

    def test_paginated_response_serialization(self) -> None:
        """应能正确序列化为 JSON 兼容字典。"""
        resp = PaginatedResponse[int](items=[1, 2, 3], has_more=True)
        data = resp.model_dump()
        assert data == {"items": [1, 2, 3], "has_more": True}

    def test_paginated_response_with_typed_models(self) -> None:
        """泛型参数为 Pydantic 模型时应正确工作。"""
        uid = uuid4()
        model = _SampleModel(id=uid, name="泛型测试")
        resp = PaginatedResponse[_SampleModel](items=[model], has_more=False)
        assert resp.items[0].id == uid
        assert resp.items[0].name == "泛型测试"
