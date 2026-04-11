"""插件模块领域模型测试，验证 Plugin 的创建与默认值。"""

from app.modules.plugin.models import PluginCreate, PluginUpdate


class TestPluginCreate:
    """验证 PluginCreate 的字段和默认值。"""

    def test_required_fields(self) -> None:
        """应正确设置必填字段。"""
        data = PluginCreate(name="测试插件", version="1.0.0")
        assert data.name == "测试插件"
        assert data.version == "1.0.0"

    def test_default_values(self) -> None:
        """可选字段应有正确的默认值。"""
        data = PluginCreate(name="插件", version="0.1.0")
        assert data.description is None
        assert data.author is None
        assert data.source_url is None
        assert data.config is None
        assert data.is_enabled is True


class TestPluginUpdate:
    """验证 PluginUpdate 的字段默认值。"""

    def test_all_fields_optional(self) -> None:
        """所有字段应为可选。"""
        data = PluginUpdate()
        assert data.name is None
        assert data.version is None
        assert data.description is None
        assert data.author is None
        assert data.source_url is None
        assert data.config is None
