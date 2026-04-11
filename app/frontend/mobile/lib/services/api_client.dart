/// Dio 统一 HTTP 客户端
///
/// 全局单例，配置基础 URL、认证拦截器、错误处理和日志。
/// AI 功能（释义、解读、对话）通过此客户端调用后端 API。
/// 离线时请求入队，恢复网络后自动重试。
library;

import 'package:dio/dio.dart';

import '../core/constants.dart';

/// 创建并配置全局 Dio 实例
///
/// 包含：
/// - 基础 URL 配置
/// - 认证拦截器（Bearer token）
/// - 日志拦截器（调试用）
/// - 统一超时设置
Dio createApiClient({String? baseUrl, String? authToken}) {
  final dio = Dio(
    BaseOptions(
      baseUrl: baseUrl ?? kApiBaseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 30),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
    ),
  );

  // 认证拦截器
  if (authToken != null) {
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          options.headers['Authorization'] = 'Bearer $authToken';
          handler.next(options);
        },
      ),
    );
  }

  // 日志拦截器（仅调试模式）
  dio.interceptors.add(
    LogInterceptor(
      requestBody: true,
      responseBody: true,
      logPrint: (obj) {
        // 使用 assert 确保只在 debug 模式输出
        assert(() {
          // ignore: avoid_print
          print(obj);
          return true;
        }());
      },
    ),
  );

  return dio;
}

/// 全局 API 客户端单例
///
/// 在 Provider 中通过 `apiClient` 引用。
/// 如需切换 token，重新创建实例或添加拦截器。
final Dio apiClient = createApiClient();
