"""ServiceMixin 测试：资源存在性检查和所有权校验。"""

import pytest

from app.common.service import ServiceMixin
from app.core.exceptions import AuthorizationError, NotFoundError
from tests.helpers import make_uuid


class _TestService(ServiceMixin):
    """继承 ServiceMixin 的测试服务类。"""

    pass


class TestGetOrRaise:
    """验证 _get_or_raise 方法行为。"""

    def test_returns_value_when_not_none(self) -> None:
        """传入非 None 值时应原样返回。"""
        svc = _TestService()
        result = svc._get_or_raise("存在的资源")
        assert result == "存在的资源"

    def test_returns_complex_object(self) -> None:
        """传入复杂对象时应原样返回。"""
        svc = _TestService()
        obj = {"id": make_uuid(), "name": "测试"}
        result = svc._get_or_raise(obj)
        assert result is obj

    def test_raises_not_found_when_none(self) -> None:
        """传入 None 时应抛出 NotFoundError。"""
        svc = _TestService()
        with pytest.raises(NotFoundError) as exc_info:
            svc._get_or_raise(None)
        assert exc_info.value.message == "资源不存在"

    def test_raises_with_custom_message(self) -> None:
        """自定义消息应传递到 NotFoundError。"""
        svc = _TestService()
        with pytest.raises(NotFoundError) as exc_info:
            svc._get_or_raise(None, message="书籍不存在")
        assert exc_info.value.message == "书籍不存在"


class TestVerifyOwner:
    """验证 _verify_owner 方法行为。"""

    def test_passes_when_owner_matches(self) -> None:
        """所有权匹配时不应抛出异常。"""
        svc = _TestService()
        uid = make_uuid()
        svc._verify_owner(uid, uid)  # 不应抛出

    def test_raises_authorization_when_mismatch(self) -> None:
        """所有权不匹配时应抛出 AuthorizationError。"""
        svc = _TestService()
        with pytest.raises(AuthorizationError) as exc_info:
            svc._verify_owner(make_uuid(), make_uuid())
        assert exc_info.value.message == "无权操作此资源"

    def test_raises_with_custom_message(self) -> None:
        """自定义消息应传递到 AuthorizationError。"""
        svc = _TestService()
        with pytest.raises(AuthorizationError) as exc_info:
            svc._verify_owner(make_uuid(), make_uuid(), message="只能操作自己的笔记")
        assert exc_info.value.message == "只能操作自己的笔记"
