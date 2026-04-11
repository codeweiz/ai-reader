"""用户模块 API 路由：注册、登录、用户信息、画像管理。"""

from uuid import UUID

from fastapi import APIRouter, Depends

from app.common.auth import get_current_user_id
from app.modules.user.deps import get_user_service
from app.modules.user.models import UserCreate, UserProfileUpdate, UserUpdate
from app.modules.user.schemas import (
    TokenResponse,
    UserCreateRequest,
    UserLoginRequest,
    UserProfileResponse,
    UserProfileUpdateRequest,
    UserResponse,
    UserUpdateRequest,
)
from app.modules.user.service import UserService

router = APIRouter(prefix="/api/user", tags=["user"])


@router.post("/register", response_model=UserResponse)
async def register(
    request: UserCreateRequest,
    service: UserService = Depends(get_user_service),
) -> UserResponse:
    """用户注册。

    使用邮箱和密码创建新账户，可选填昵称。
    """
    data = UserCreate(
        email=request.email,
        password=request.password,
        nickname=request.nickname,
    )
    user = await service.register(data)
    return UserResponse.model_validate(user, from_attributes=True)


@router.post("/login", response_model=TokenResponse)
async def login(
    request: UserLoginRequest,
    service: UserService = Depends(get_user_service),
) -> TokenResponse:
    """用户登录，返回 JWT 访问令牌。"""
    _user, token = await service.login(request.email, request.password)
    return TokenResponse(access_token=token)


@router.get("/me", response_model=UserResponse)
async def get_me(
    user_id: UUID = Depends(get_current_user_id),
    service: UserService = Depends(get_user_service),
) -> UserResponse:
    """获取当前登录用户信息。"""
    user = await service.get_user(user_id)
    return UserResponse.model_validate(user, from_attributes=True)


@router.put("/me", response_model=UserResponse)
async def update_me(
    request: UserUpdateRequest,
    user_id: UUID = Depends(get_current_user_id),
    service: UserService = Depends(get_user_service),
) -> UserResponse:
    """更新当前登录用户信息（昵称、头像）。"""
    data = UserUpdate(nickname=request.nickname, avatar_url=request.avatar_url)
    user = await service.update_user(user_id, data)
    return UserResponse.model_validate(user, from_attributes=True)


@router.get("/me/profile", response_model=UserProfileResponse)
async def get_profile(
    user_id: UUID = Depends(get_current_user_id),
    service: UserService = Depends(get_user_service),
) -> UserProfileResponse:
    """获取当前用户画像。"""
    profile = await service.get_profile(user_id)
    return UserProfileResponse.model_validate(profile, from_attributes=True)


@router.put("/me/profile", response_model=UserProfileResponse)
async def update_profile(
    request: UserProfileUpdateRequest,
    user_id: UUID = Depends(get_current_user_id),
    service: UserService = Depends(get_user_service),
) -> UserProfileResponse:
    """更新当前用户画像（阅读偏好、认知水平等）。"""
    data = UserProfileUpdate(
        reading_preference=request.reading_preference,
        cognitive_level=request.cognitive_level,
        english_level=request.english_level,
        interests=request.interests,
    )
    profile = await service.update_profile(user_id, data)
    return UserProfileResponse.model_validate(profile, from_attributes=True)
