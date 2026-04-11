/// 音色偏好存储服务
///
/// 使用 Hive KV 存储用户的 TTS 音色偏好。
/// 支持按书籍维度存储（每本书可以有不同的音色）和全局默认。
/// 离线优先：偏好数据完全本地存储，无需网络。
library;

import 'package:hive/hive.dart';

/// 音色偏好服务 — 记住用户的朗读音色选择
///
/// 存储层次：
/// 1. 书籍级别偏好 — 用户为某本书单独选择的音色
/// 2. 全局默认偏好 — 没有书籍级别偏好时的兜底
/// 3. 自动匹配 — 以上都没有时由 VoiceProfileMatcher 按书籍类型匹配
///
/// 使用示例：
/// ```dart
/// final service = VoicePreferenceService();
/// await service.init();
/// await service.setBookPreference('book-123', 'literature');
/// final key = service.getPreference('book-123'); // 'literature'
/// ```
class VoicePreferenceService {
  /// 构造音色偏好服务
  ///
  /// [hiveInterface] 可选的 Hive 接口，用于测试时注入。
  /// 默认使用全局 Hive 实例。
  VoicePreferenceService({HiveInterface? hiveInterface})
    : _hive = hiveInterface ?? Hive;

  final HiveInterface _hive;

  /// Hive box 名称
  static const String boxName = 'voice_preferences';

  /// 全局默认偏好的 key
  static const String globalDefaultKey = '__global_default__';

  /// 缓存的 box 引用
  Box<String>? _box;

  /// 是否已初始化
  bool get isInitialized => _box?.isOpen == true;

  /// 初始化 Hive box
  ///
  /// 必须在使用其他方法前调用。
  /// 重复调用是安全的（已打开的 box 不会重复打开）。
  Future<void> init() async {
    if (_box?.isOpen == true) return;
    _box = await _hive.openBox<String>(boxName);
  }

  /// 获取内部 box（带初始化检查）
  Box<String> get _safeBox {
    final box = _box;
    if (box == null || !box.isOpen) {
      throw StateError('VoicePreferenceService 尚未初始化，请先调用 init()');
    }
    return box;
  }

  /// 获取某本书的音色偏好 key
  ///
  /// 优先返回书籍级别偏好，其次返回全局默认偏好。
  /// 两者都没有时返回 null（调用方应回退到自动匹配）。
  String? getPreference(String bookId) {
    final box = _safeBox;
    return box.get(bookId) ?? box.get(globalDefaultKey);
  }

  /// 获取书籍级别偏好（不含全局默认兜底）
  ///
  /// 仅返回为该书籍显式设置的偏好，不会回退到全局默认。
  /// 用于 UI 展示"该书是否有独立设置"。
  String? getBookOnlyPreference(String bookId) {
    return _safeBox.get(bookId);
  }

  /// 获取全局默认偏好
  String? getGlobalDefault() {
    return _safeBox.get(globalDefaultKey);
  }

  /// 保存某本书的音色偏好
  ///
  /// [bookId] 书籍 ID
  /// [profileKey] 音色配置 key（对应 VoiceProfileMatcher.profiles 中的 key）
  Future<void> setBookPreference(String bookId, String profileKey) async {
    await _safeBox.put(bookId, profileKey);
  }

  /// 设置全局默认音色
  ///
  /// 当书籍没有独立偏好时，使用此全局默认。
  Future<void> setGlobalDefault(String profileKey) async {
    await _safeBox.put(globalDefaultKey, profileKey);
  }

  /// 清除某本书的音色偏好
  ///
  /// 清除后该书会回退到全局默认（如果有），或自动匹配。
  Future<void> clearBookPreference(String bookId) async {
    await _safeBox.delete(bookId);
  }

  /// 清除全局默认偏好
  Future<void> clearGlobalDefault() async {
    await _safeBox.delete(globalDefaultKey);
  }

  /// 清除所有偏好（重置）
  Future<void> clearAll() async {
    await _safeBox.clear();
  }
}
