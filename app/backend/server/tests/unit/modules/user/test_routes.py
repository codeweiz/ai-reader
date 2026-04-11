"""用户模块 API 路由测试（HTTP 集成测试）。"""

import pytest
from httpx import AsyncClient


class TestRegisterRoute:
    """验证 POST /api/user/register 端点。"""

    async def test_register_success(self, client: AsyncClient) -> None:
        """合法注册请求应返回 200 和用户信息。"""
        resp = await client.post(
            "/api/user/register",
            json={
                "email": "route-reg@test.com",
                "password": "secure123",
                "nickname": "路由测试",
            },
        )

        assert resp.status_code == 200
        data = resp.json()
        assert data["email"] == "route-reg@test.com"
        assert data["nickname"] == "路由测试"
        assert "hashed_password" not in data
        assert "id" in data

    async def test_register_duplicate_email(self, client: AsyncClient) -> None:
        """重复邮箱注册应返回 422。"""
        payload = {"email": "route-dup@test.com", "password": "secure123"}
        await client.post("/api/user/register", json=payload)

        resp = await client.post("/api/user/register", json=payload)

        assert resp.status_code == 422
        assert "该邮箱已注册" in resp.json()["message"]

    async def test_register_invalid_email(self, client: AsyncClient) -> None:
        """无效邮箱格式应返回 422。"""
        resp = await client.post(
            "/api/user/register",
            json={"email": "not-an-email", "password": "secure123"},
        )

        assert resp.status_code == 422


class TestLoginRoute:
    """验证 POST /api/user/login 端点。"""

    async def test_login_success(self, client: AsyncClient) -> None:
        """正确凭据应返回 JWT 令牌。"""
        await client.post(
            "/api/user/register",
            json={"email": "route-login@test.com", "password": "secure123"},
        )

        resp = await client.post(
            "/api/user/login",
            json={"email": "route-login@test.com", "password": "secure123"},
        )

        assert resp.status_code == 200
        data = resp.json()
        assert "access_token" in data
        assert data["token_type"] == "bearer"

    async def test_login_wrong_password(self, client: AsyncClient) -> None:
        """密码错误应返回 401。"""
        await client.post(
            "/api/user/register",
            json={"email": "route-wrongpwd@test.com", "password": "secure123"},
        )

        resp = await client.post(
            "/api/user/login",
            json={"email": "route-wrongpwd@test.com", "password": "wrong"},
        )

        assert resp.status_code == 401
        assert "邮箱或密码错误" in resp.json()["message"]

    async def test_login_nonexistent_email(self, client: AsyncClient) -> None:
        """不存在的邮箱应返回 401。"""
        resp = await client.post(
            "/api/user/login",
            json={"email": "nobody@test.com", "password": "secure123"},
        )

        assert resp.status_code == 401


class TestGetMeRoute:
    """验证 GET /api/user/me 端点。"""

    async def _register_and_login(
        self,
        client: AsyncClient,
        email: str,
    ) -> str:
        """辅助方法：注册用户并登录，返回 JWT 令牌。"""
        await client.post(
            "/api/user/register",
            json={"email": email, "password": "secure123"},
        )
        resp = await client.post(
            "/api/user/login",
            json={"email": email, "password": "secure123"},
        )
        return resp.json()["access_token"]

    async def test_get_me_success(self, client: AsyncClient) -> None:
        """携带有效令牌应返回用户信息。"""
        token = await self._register_and_login(client, "route-me@test.com")

        resp = await client.get(
            "/api/user/me",
            headers={"Authorization": f"Bearer {token}"},
        )

        assert resp.status_code == 200
        assert resp.json()["email"] == "route-me@test.com"

    async def test_get_me_no_auth(self, client: AsyncClient) -> None:
        """无认证头应返回 422（缺少必需 header）。"""
        resp = await client.get("/api/user/me")

        assert resp.status_code == 422

    async def test_get_me_invalid_token(self, client: AsyncClient) -> None:
        """无效令牌应返回 401。"""
        resp = await client.get(
            "/api/user/me",
            headers={"Authorization": "Bearer invalid-token"},
        )

        assert resp.status_code == 401


class TestUpdateMeRoute:
    """验证 PUT /api/user/me 端点。"""

    async def _register_and_login(
        self,
        client: AsyncClient,
        email: str,
    ) -> str:
        """辅助方法：注册用户并登录，返回 JWT 令牌。"""
        await client.post(
            "/api/user/register",
            json={"email": email, "password": "secure123"},
        )
        resp = await client.post(
            "/api/user/login",
            json={"email": email, "password": "secure123"},
        )
        return resp.json()["access_token"]

    async def test_update_nickname(self, client: AsyncClient) -> None:
        """应成功更新昵称。"""
        token = await self._register_and_login(
            client,
            "route-upnick@test.com",
        )

        resp = await client.put(
            "/api/user/me",
            headers={"Authorization": f"Bearer {token}"},
            json={"nickname": "更新的昵称"},
        )

        assert resp.status_code == 200
        assert resp.json()["nickname"] == "更新的昵称"

    async def test_update_without_auth(self, client: AsyncClient) -> None:
        """无认证应返回 422。"""
        resp = await client.put(
            "/api/user/me",
            json={"nickname": "未授权"},
        )

        assert resp.status_code == 422


class TestProfileRoutes:
    """验证 GET/PUT /api/user/me/profile 端点。"""

    async def _register_and_login(
        self,
        client: AsyncClient,
        email: str,
    ) -> str:
        """辅助方法：注册用户并登录，返回 JWT 令牌。"""
        await client.post(
            "/api/user/register",
            json={"email": email, "password": "secure123"},
        )
        resp = await client.post(
            "/api/user/login",
            json={"email": email, "password": "secure123"},
        )
        return resp.json()["access_token"]

    async def test_get_profile_not_found(self, client: AsyncClient) -> None:
        """新用户无画像应返回 404。"""
        token = await self._register_and_login(
            client,
            "route-noprof@test.com",
        )

        resp = await client.get(
            "/api/user/me/profile",
            headers={"Authorization": f"Bearer {token}"},
        )

        assert resp.status_code == 404

    async def test_update_profile_creates(self, client: AsyncClient) -> None:
        """更新不存在的画像应自动创建。"""
        token = await self._register_and_login(
            client,
            "route-createprof@test.com",
        )

        resp = await client.put(
            "/api/user/me/profile",
            headers={"Authorization": f"Bearer {token}"},
            json={"reading_preference": "科幻", "english_level": "中级"},
        )

        assert resp.status_code == 200
        data = resp.json()
        assert data["reading_preference"] == "科幻"
        assert data["english_level"] == "中级"

    async def test_get_profile_after_create(self, client: AsyncClient) -> None:
        """创建画像后应能正常获取。"""
        token = await self._register_and_login(
            client,
            "route-getprof@test.com",
        )

        await client.put(
            "/api/user/me/profile",
            headers={"Authorization": f"Bearer {token}"},
            json={"interests": "编程"},
        )

        resp = await client.get(
            "/api/user/me/profile",
            headers={"Authorization": f"Bearer {token}"},
        )

        assert resp.status_code == 200
        assert resp.json()["interests"] == "编程"

    async def test_update_existing_profile(self, client: AsyncClient) -> None:
        """更新已存在的画像应修改字段。"""
        token = await self._register_and_login(
            client,
            "route-updprof@test.com",
        )

        await client.put(
            "/api/user/me/profile",
            headers={"Authorization": f"Bearer {token}"},
            json={"reading_preference": "科幻"},
        )

        resp = await client.put(
            "/api/user/me/profile",
            headers={"Authorization": f"Bearer {token}"},
            json={"reading_preference": "历史", "cognitive_level": "高级"},
        )

        assert resp.status_code == 200
        data = resp.json()
        assert data["reading_preference"] == "历史"
        assert data["cognitive_level"] == "高级"
