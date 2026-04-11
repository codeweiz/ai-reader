"""路由辅助工具测试：分页参数提取。"""

from uuid import uuid4

from app.common.route_helpers import PaginationParams, pagination_params


class TestPaginationParams:
    """验证 PaginationParams 数据类。"""

    def test_default_values(self) -> None:
        """默认分页参数：before=None, limit=20。"""
        params = pagination_params()
        assert isinstance(params, PaginationParams)
        assert params.before is None
        assert params.limit == 20

    def test_with_before_and_limit(self) -> None:
        """传入 before 和 limit 应正确设置。"""
        uid = uuid4()
        params = pagination_params(before=uid, limit=50)
        assert params.before == uid
        assert params.limit == 50

    def test_with_only_limit(self) -> None:
        """仅传入 limit 时 before 应为 None。"""
        params = pagination_params(limit=10)
        assert params.before is None
        assert params.limit == 10

    def test_with_only_before(self) -> None:
        """仅传入 before 时 limit 应为默认值 20。"""
        uid = uuid4()
        params = pagination_params(before=uid)
        assert params.before == uid
        assert params.limit == 20
