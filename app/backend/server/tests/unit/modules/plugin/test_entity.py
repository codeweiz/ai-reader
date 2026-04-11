"""PluginEntity 实体定义测试。"""

from app.modules.plugin.entity import PluginEntity


class TestPluginEntity:
    """验证 PluginEntity 的表定义和字段配置。"""

    def test_tablename_is_plugins(self) -> None:
        """表名应为 plugins。"""
        assert PluginEntity.__tablename__ == "plugins"

    def test_has_required_columns(self) -> None:
        """应包含所有必需列。"""
        column_names = {c.name for c in PluginEntity.__table__.columns}
        expected = {
            "id", "user_id", "name", "version",
            "description", "author", "source_url", "config",
            "is_enabled", "installed_at",
            "deleted_at", "created_at", "updated_at",
        }
        assert expected.issubset(column_names)

    def test_user_id_is_indexed(self) -> None:
        """user_id 列应有索引。"""
        col = PluginEntity.__table__.columns["user_id"]
        assert col.index is True

    def test_user_id_is_not_nullable(self) -> None:
        """user_id 列不可为空。"""
        col = PluginEntity.__table__.columns["user_id"]
        assert col.nullable is False

    def test_name_is_not_nullable(self) -> None:
        """name 列不可为空。"""
        col = PluginEntity.__table__.columns["name"]
        assert col.nullable is False

    def test_version_is_not_nullable(self) -> None:
        """version 列不可为空。"""
        col = PluginEntity.__table__.columns["version"]
        assert col.nullable is False

    def test_is_enabled_defaults_to_true(self) -> None:
        """is_enabled 默认值应为 true。"""
        col = PluginEntity.__table__.columns["is_enabled"]
        assert col.server_default.arg == "true"

    def test_is_enabled_is_not_nullable(self) -> None:
        """is_enabled 列不可为空。"""
        col = PluginEntity.__table__.columns["is_enabled"]
        assert col.nullable is False

    def test_installed_at_is_not_nullable(self) -> None:
        """installed_at 列不可为空。"""
        col = PluginEntity.__table__.columns["installed_at"]
        assert col.nullable is False

    def test_optional_fields_are_nullable(self) -> None:
        """可选字段应为可空。"""
        nullable_fields = ["description", "author", "source_url", "config"]
        for field_name in nullable_fields:
            col = PluginEntity.__table__.columns[field_name]
            assert col.nullable is True, f"{field_name} 应为可空"

    def test_deleted_at_is_nullable(self) -> None:
        """deleted_at 应为可空，支持软删除。"""
        col = PluginEntity.__table__.columns["deleted_at"]
        assert col.nullable is True
