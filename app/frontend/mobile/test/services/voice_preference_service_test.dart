/// VoicePreferenceService 单元测试
///
/// 使用 Hive 临时目录测试音色偏好的存储、读取、优先级和清除逻辑。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

import 'package:ai_reader/services/voice_preference_service.dart';

void main() {
  late Directory tempDir;
  late HiveInterface hive;
  late VoicePreferenceService service;

  setUp(() async {
    // 每个测试使用独立的临时目录，避免互相干扰
    tempDir = await Directory.systemTemp.createTemp('voice_pref_test_');
    hive = Hive;
    hive.init(tempDir.path);
    service = VoicePreferenceService(hiveInterface: hive);
    await service.init();
  });

  tearDown(() async {
    await hive.close();
    // 清理临时目录
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  group('VoicePreferenceService', () {
    group('初始化', () {
      test('init 后 isInitialized 应为 true', () {
        expect(service.isInitialized, isTrue);
      });

      test('重复调用 init 应安全无异常', () async {
        await service.init();
        await service.init();
        expect(service.isInitialized, isTrue);
      });
    });

    group('书籍偏好', () {
      test('setBookPreference 后 getPreference 应返回对应 key', () async {
        await service.setBookPreference('book-1', 'literature');

        expect(service.getPreference('book-1'), 'literature');
      });

      test('getBookOnlyPreference 应仅返回书籍级别偏好', () async {
        await service.setBookPreference('book-1', 'poetry');

        expect(service.getBookOnlyPreference('book-1'), 'poetry');
      });

      test('未设置书籍偏好时 getBookOnlyPreference 应返回 null', () {
        expect(service.getBookOnlyPreference('book-nonexist'), isNull);
      });

      test('可为不同书籍设置不同偏好', () async {
        await service.setBookPreference('book-1', 'literature');
        await service.setBookPreference('book-2', 'technical');
        await service.setBookPreference('book-3', 'poetry');

        expect(service.getPreference('book-1'), 'literature');
        expect(service.getPreference('book-2'), 'technical');
        expect(service.getPreference('book-3'), 'poetry');
      });

      test('覆盖书籍偏好应生效', () async {
        await service.setBookPreference('book-1', 'literature');
        await service.setBookPreference('book-1', 'history');

        expect(service.getPreference('book-1'), 'history');
      });
    });

    group('全局默认偏好', () {
      test('setGlobalDefault 后 getGlobalDefault 应返回对应 key', () async {
        await service.setGlobalDefault('philosophy');

        expect(service.getGlobalDefault(), 'philosophy');
      });

      test('未设置时 getGlobalDefault 应返回 null', () {
        expect(service.getGlobalDefault(), isNull);
      });
    });

    group('偏好优先级', () {
      test('书籍偏好应优先于全局默认', () async {
        await service.setGlobalDefault('technical');
        await service.setBookPreference('book-1', 'literature');

        expect(service.getPreference('book-1'), 'literature');
      });

      test('没有书籍偏好时应回退到全局默认', () async {
        await service.setGlobalDefault('technical');

        expect(service.getPreference('book-no-pref'), 'technical');
      });

      test('都没有时应返回 null', () {
        expect(service.getPreference('book-empty'), isNull);
      });
    });

    group('清除偏好', () {
      test('clearBookPreference 后应回退到全局默认', () async {
        await service.setGlobalDefault('technical');
        await service.setBookPreference('book-1', 'literature');

        // 清除书籍偏好
        await service.clearBookPreference('book-1');

        // 应回退到全局默认
        expect(service.getPreference('book-1'), 'technical');
        expect(service.getBookOnlyPreference('book-1'), isNull);
      });

      test('clearBookPreference 无全局默认时应返回 null', () async {
        await service.setBookPreference('book-1', 'literature');

        await service.clearBookPreference('book-1');

        expect(service.getPreference('book-1'), isNull);
      });

      test('clearGlobalDefault 应清除全局默认', () async {
        await service.setGlobalDefault('technical');

        await service.clearGlobalDefault();

        expect(service.getGlobalDefault(), isNull);
      });

      test('clearAll 应清除所有偏好', () async {
        await service.setGlobalDefault('technical');
        await service.setBookPreference('book-1', 'literature');
        await service.setBookPreference('book-2', 'poetry');

        await service.clearAll();

        expect(service.getPreference('book-1'), isNull);
        expect(service.getPreference('book-2'), isNull);
        expect(service.getGlobalDefault(), isNull);
      });
    });

    group('异常处理', () {
      test('未初始化时调用 getPreference 应抛出 StateError', () async {
        // 创建一个未初始化的新实例
        final uninitService = VoicePreferenceService(hiveInterface: hive);
        // 关闭当前 box 使其不可用
        await hive.close();

        expect(() => uninitService.getPreference('book-1'), throwsStateError);
      });
    });
  });
}
