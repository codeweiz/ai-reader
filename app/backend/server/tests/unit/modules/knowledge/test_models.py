"""知识模块领域模型测试，验证 KnowledgeLink、ThemeCard、ThemeCardItem 的创建与默认值。"""

from app.modules.knowledge.models import (
    KnowledgeLinkCreate,
    ThemeCardCreate,
    ThemeCardItemCreate,
    ThemeCardUpdate,
)
from tests.helpers import make_uuid


class TestKnowledgeLinkCreate:
    """验证 KnowledgeLinkCreate 的字段和默认值。"""

    def test_required_fields(self) -> None:
        """应正确设置必填字段。"""
        data = KnowledgeLinkCreate(
            source_type="note",
            source_id=make_uuid(),
            target_type="note",
            target_id=make_uuid(),
            relationship_type="similar",
        )
        assert data.source_type == "note"
        assert data.relationship_type == "similar"

    def test_optional_fields_default_none(self) -> None:
        """可选字段默认应为 None。"""
        data = KnowledgeLinkCreate(
            source_type="note",
            source_id=make_uuid(),
            target_type="book",
            target_id=make_uuid(),
            relationship_type="references",
        )
        assert data.similarity_score is None
        assert data.description is None


class TestThemeCardCreate:
    """验证 ThemeCardCreate 的字段和默认值。"""

    def test_required_fields(self) -> None:
        """应正确设置必填字段。"""
        data = ThemeCardCreate(title="测试主题")
        assert data.title == "测试主题"

    def test_optional_fields_default_none(self) -> None:
        """可选字段默认应为 None。"""
        data = ThemeCardCreate(title="主题")
        assert data.description is None
        assert data.topic is None
        assert data.cover_image_url is None
        assert data.ai_summary is None


class TestThemeCardUpdate:
    """验证 ThemeCardUpdate 的字段默认值。"""

    def test_all_fields_optional(self) -> None:
        """所有字段应为可选。"""
        data = ThemeCardUpdate()
        assert data.title is None
        assert data.description is None
        assert data.topic is None


class TestThemeCardItemCreate:
    """验证 ThemeCardItemCreate 的字段和默认值。"""

    def test_required_fields(self) -> None:
        """应正确设置必填字段。"""
        data = ThemeCardItemCreate(
            source_type="note",
            source_id=make_uuid(),
        )
        assert data.source_type == "note"

    def test_sort_order_defaults_to_zero(self) -> None:
        """sort_order 默认应为 0。"""
        data = ThemeCardItemCreate(
            source_type="highlight",
            source_id=make_uuid(),
        )
        assert data.sort_order == 0
