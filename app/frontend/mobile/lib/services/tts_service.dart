/// TTS 语音播报服务
///
/// 封装文本转语音功能。当前使用系统 TTS 引擎（flutter_tts），
/// 后续计划替换为火山引擎豆包 TTS（更自然、更有情感）。
/// 接口设计已预留火山引擎切换点。
library;

import 'package:flutter_tts/flutter_tts.dart';

import 'voice_profile_matcher.dart';

/// TTS 播放状态
enum TtsState {
  /// 停止/空闲
  stopped,

  /// 正在播放
  playing,

  /// 已暂停
  paused,
}

/// TTS 语音播报服务
///
/// 提供朗读、暂停、继续、停止等操作。
/// 支持根据书籍类型自动调整语音参数（语速、音调）。
///
/// 使用示例：
/// ```dart
/// final tts = TtsService();
/// await tts.init();
/// await tts.applyVoiceProfile(profile);
/// await tts.speak('要朗读的文本');
/// ```
class TtsService {
  /// 构造 TTS 服务
  ///
  /// [ttsFactory] 可选的工厂方法，用于测试时注入替身。
  /// 默认创建真实的 [FlutterTts] 实例。
  TtsService({FlutterTts Function()? ttsFactory})
    : _ttsFactory = ttsFactory ?? (() => FlutterTts());

  final FlutterTts Function() _ttsFactory;

  FlutterTts? _tts;

  /// 当前播放状态
  TtsState _state = TtsState.stopped;

  /// 当前正在朗读的文本（用于 UI 展示）
  String _currentText = '';

  /// 状态变更回调（用于通知 UI 刷新）
  void Function(TtsState state)? onStateChanged;

  /// 是否已初始化
  bool get isInitialized => _tts != null;

  /// 当前播放状态
  TtsState get state => _state;

  /// 是否正在播放
  bool get isPlaying => _state == TtsState.playing;

  /// 是否已暂停
  bool get isPaused => _state == TtsState.paused;

  /// 当前朗读文本（截断显示用）
  String get currentText => _currentText;

  /// 初始化 TTS 引擎
  ///
  /// 设置默认语言为中文，语速适配阅读场景（偏慢）。
  /// 注册播放完成、开始、暂停等回调。
  Future<void> init() async {
    _tts = _ttsFactory();
    await _tts!.setLanguage('zh-CN');
    await _tts!.setSpeechRate(0.5);
    await _tts!.setVolume(1.0);
    await _tts!.setPitch(1.0);

    // 监听播放状态变化
    _tts!.setCompletionHandler(() {
      _updateState(TtsState.stopped);
      _currentText = '';
    });

    _tts!.setCancelHandler(() {
      _updateState(TtsState.stopped);
      _currentText = '';
    });

    _tts!.setPauseHandler(() {
      _updateState(TtsState.paused);
    });

    _tts!.setContinueHandler(() {
      _updateState(TtsState.playing);
    });

    _tts!.setStartHandler(() {
      _updateState(TtsState.playing);
    });
  }

  /// 更新状态并通知回调
  void _updateState(TtsState newState) {
    _state = newState;
    onStateChanged?.call(newState);
  }

  /// 朗读文本
  ///
  /// 如果正在播放其他内容，先停止再开始新的朗读。
  /// [text] 要朗读的文本，空文本会被忽略。
  Future<void> speak(String text) async {
    if (_tts == null) return;
    if (text.trim().isEmpty) return;

    _currentText = text;
    _updateState(TtsState.playing);
    await _tts!.speak(text);
  }

  /// 暂停播放
  ///
  /// 仅在播放状态下有效。系统 TTS 不一定支持暂停，
  /// 若不支持则等效于停止。
  Future<void> pause() async {
    if (_tts == null || _state != TtsState.playing) return;
    await _tts!.pause();
    // 状态通过 setPauseHandler 回调更新
  }

  /// 继续播放
  ///
  /// 仅在暂停状态下有效。
  /// 系统 TTS 的 pause/resume 支持因平台而异。
  Future<void> resume() async {
    if (_tts == null || _state != TtsState.paused) return;
    // flutter_tts 暂未提供通用 resume，使用 speak 重新朗读
    // 后续火山引擎 TTS 可实现真正的断点续播
    await _tts!.speak(_currentText);
  }

  /// 停止播放
  ///
  /// 无论当前状态如何，立即停止播放并清空文本。
  Future<void> stop() async {
    if (_tts == null) return;
    await _tts!.stop();
    _updateState(TtsState.stopped);
    _currentText = '';
  }

  /// 根据书籍类型调整语音参数
  ///
  /// [profile] 包含语速、音调等参数的配置。
  /// 系统 TTS 音色有限，主要调整语速和音调。
  /// 后续火山引擎可通过 voiceType 选择具体音色。
  Future<void> applyVoiceProfile(BookVoiceProfile profile) async {
    if (_tts == null) return;
    await _tts!.setSpeechRate(profile.speechRate);
    await _tts!.setPitch(profile.pitch);
  }

  /// 释放 TTS 资源
  ///
  /// 页面退出时必须调用，防止后台继续播放。
  Future<void> dispose() async {
    await _tts?.stop();
    _state = TtsState.stopped;
    _currentText = '';
    onStateChanged = null;
  }
}
