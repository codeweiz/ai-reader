"""CreationEntity 实体定义测试。"""

from app.modules.creation.entity import CreationEntity


class TestCreationEntity:
    """验证 CreationEntity 的表定义和字段配置。"""

    def test_tablename_is_creations(self) -> None:
        """表名应为 creations。"""
        assert CreationEntity.__tablename__ == "creations"

    def test_has_required_columns(self) -> None:
        """应包含所有必需列。"""
        column_names = {c.name for c in CreationEntity.__table__.columns}
        expected = {
            "id", "user_id", "title", "content",
            "status", "platform", "word_count",
            "deleted_at", "created_at", "updated_at",
        }
        assert expected.issubset(column_names)

    def test_user_id_is_indexed(self) -> None:
        """user_id 列应有索引。"""
        col = CreationEntity.__table__.columns["user_id"]
        assert col.index is True

    def test_user_id_is_not_nullable(self) -> None:
        """user_id 列不可为空。"""
        col = CreationEntity.__table__.columns["user_id"]
        assert col.nullable is False

    def test_title_is_not_nullable(self) -> None:
        """title 列不可为空。"""
        col = CreationEntity.__table__.columns["title"]
        assert col.nullable is False

    def test_content_is_nullable(self) -> None:
        """content 列应为可空（草稿可能暂无内容）。"""
        col = CreationEntity.__table__.columns["content"]
        assert col.nullable is True

    def test_status_defaults_to_draft(self) -> None:
        """status 默认值应为 draft。"""
        col = CreationEntity.__table__.columns["status"]
        assert col.server_default.arg == "draft"

    def test_platform_is_nullable(self) -> None:
        """platform 列应为可空。"""
        col = CreationEntity.__table__.columns["platform"]
        assert col.nullable is True

    def test_deleted_at_is_nullable(self) -> None:
        """deleted_at 应为可空，支持软删除。"""
        col = CreationEntity.__table__.columns["deleted_at"]
        assert col.nullable is True
