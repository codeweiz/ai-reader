"""数据库公共组件测试（Mixin 等）。"""

from datetime import datetime

from sqlalchemy import DateTime
from sqlalchemy.dialects.postgresql import UUID

from app.common.db import Base, SoftDeleteMixin, TimestampMixin, UUIDMixin


class _TestEntity(Base, UUIDMixin, TimestampMixin, SoftDeleteMixin):
    """仅用于测试的临时实体，验证 Mixin 字段注入。"""

    __tablename__ = "_test_mixin_entity"


class TestUUIDMixin:
    """验证 UUIDMixin 字段注入。"""

    def test_id_column_exists(self) -> None:
        """应注入 UUID 主键列。"""
        col = _TestEntity.__table__.columns["id"]
        assert isinstance(col.type, UUID)
        assert col.primary_key is True


class TestTimestampMixin:
    """验证 TimestampMixin 字段注入。"""

    def test_created_at_column_exists(self) -> None:
        """应注入 created_at 列。"""
        col = _TestEntity.__table__.columns["created_at"]
        assert isinstance(col.type, DateTime)
        assert col.nullable is False

    def test_updated_at_column_exists(self) -> None:
        """应注入 updated_at 列。"""
        col = _TestEntity.__table__.columns["updated_at"]
        assert isinstance(col.type, DateTime)
        assert col.nullable is False


class TestSoftDeleteMixin:
    """验证 SoftDeleteMixin 字段注入。"""

    def test_deleted_at_column_exists(self) -> None:
        """应注入 deleted_at 列。"""
        col = _TestEntity.__table__.columns["deleted_at"]
        assert isinstance(col.type, DateTime)

    def test_deleted_at_is_nullable(self) -> None:
        """deleted_at 应为可空（None 表示未删除）。"""
        col = _TestEntity.__table__.columns["deleted_at"]
        assert col.nullable is True

    def test_deleted_at_has_no_server_default(self) -> None:
        """deleted_at 不应有 server_default（由 nullable=True 隐含默认 NULL）。"""
        col = _TestEntity.__table__.columns["deleted_at"]
        assert col.server_default is None
