"""创作模块领域模型测试，验证 Creation、CreationMaterial 的创建与默认值。"""

from app.modules.creation.models import (
    CreationCreate,
    CreationMaterialCreate,
    CreationUpdate,
)
from tests.helpers import make_uuid


class TestCreationCreate:
    """验证 CreationCreate 的字段和默认值。"""

    def test_required_fields(self) -> None:
        """应正确设置必填字段。"""
        data = CreationCreate(title="测试创作")
        assert data.title == "测试创作"

    def test_default_values(self) -> None:
        """可选字段应有正确的默认值。"""
        data = CreationCreate(title="默认测试")
        assert data.content is None
        assert data.status == "draft"
        assert data.platform is None
        assert data.word_count == 0


class TestCreationUpdate:
    """验证 CreationUpdate 的字段默认值。"""

    def test_all_fields_optional(self) -> None:
        """所有字段应为可选。"""
        data = CreationUpdate()
        assert data.title is None
        assert data.content is None
        assert data.status is None
        assert data.platform is None
        assert data.word_count is None


class TestCreationMaterialCreate:
    """验证 CreationMaterialCreate 的字段和默认值。"""

    def test_required_fields(self) -> None:
        """应正确设置必填字段。"""
        data = CreationMaterialCreate(
            source_type="note",
            source_id=make_uuid(),
        )
        assert data.source_type == "note"

    def test_default_values(self) -> None:
        """可选字段应有正确的默认值。"""
        data = CreationMaterialCreate(
            source_type="highlight",
            source_id=make_uuid(),
        )
        assert data.excerpt is None
        assert data.sort_order == 0
