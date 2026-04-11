/// API 客户端测试
///
/// 验证 Dio 实例配置（baseUrl、超时、拦截器）。
import 'package:flutter_test/flutter_test.dart';

import 'package:ai_reader/core/constants.dart';
import 'package:ai_reader/services/api_client.dart';

void main() {
  group('createApiClient', () {
    test('默认 baseUrl 应为 kApiBaseUrl', () {
      final client = createApiClient();
      expect(client.options.baseUrl, kApiBaseUrl);
    });

    test('应支持自定义 baseUrl', () {
      final client = createApiClient(baseUrl: 'http://custom:9999');
      expect(client.options.baseUrl, 'http://custom:9999');
    });

    test('连接超时应为 10 秒', () {
      final client = createApiClient();
      expect(client.options.connectTimeout, const Duration(seconds: 10));
    });

    test('接收超时应为 30 秒', () {
      final client = createApiClient();
      expect(client.options.receiveTimeout, const Duration(seconds: 30));
    });

    test('Content-Type 应为 application/json', () {
      final client = createApiClient();
      expect(client.options.headers['Content-Type'], 'application/json');
    });

    test('提供 authToken 时应添加认证拦截器', () {
      final client = createApiClient(authToken: 'test-token');
      // 至少有认证拦截器和日志拦截器
      expect(client.interceptors.length, greaterThanOrEqualTo(2));
    });

    test('不提供 authToken 时只有日志拦截器', () {
      final client = createApiClient();
      // 只有日志拦截器
      expect(client.interceptors.length, 1);
    });
  });

  group('apiClient 单例', () {
    test('应为非空 Dio 实例', () {
      expect(apiClient, isNotNull);
      expect(apiClient.options.baseUrl, kApiBaseUrl);
    });
  });
}
