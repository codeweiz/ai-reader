/// 音色匹配器
///
/// 根据书籍类型/分类自动匹配合适的语音参数。
/// 当前基于关键词规则匹配，后续替换为火山引擎时
/// 可结合 voice_type ID 选择真人音色。
library;

/// 书籍语音配置
///
/// 封装 TTS 引擎的语音参数，不同类型的书籍
/// 使用不同的语速、音调，营造贴合内容的朗读氛围。
class BookVoiceProfile {
  const BookVoiceProfile({
    required this.name,
    required this.speechRate,
    required this.pitch,
    this.voiceType,
  });

  /// 配置名称（用于展示）
  final String name;

  /// 语速（0.0 ~ 1.0，系统 TTS 标准范围）
  final double speechRate;

  /// 音调（0.5 ~ 2.0）
  final double pitch;

  /// 预留：火山引擎 voice_type ID
  final String? voiceType;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BookVoiceProfile &&
          runtimeType == other.runtimeType &&
          name == other.name &&
          speechRate == other.speechRate &&
          pitch == other.pitch &&
          voiceType == other.voiceType;

  @override
  int get hashCode => Object.hash(name, speechRate, pitch, voiceType);

  @override
  String toString() =>
      'BookVoiceProfile(name: $name, speechRate: $speechRate, pitch: $pitch)';
}

/// 音色匹配器 — 根据书籍元数据自动选择语音参数
///
/// 通过关键词匹配书籍的分类、简介、标题，
/// 返回最适合的语音配置。匹配不到时返回默认配置。
class VoiceProfileMatcher {
  /// 预定义音色配置表
  ///
  /// key 为分类标识，value 为对应的语音参数。
  /// 每个配置的语速和音调针对该类型内容优化。
  static const Map<String, BookVoiceProfile> profiles = {
    'literature': BookVoiceProfile(name: '温暖叙述', speechRate: 0.45, pitch: 1.0),
    'technical': BookVoiceProfile(name: '清晰讲解', speechRate: 0.55, pitch: 1.0),
    'children': BookVoiceProfile(name: '活泼欢快', speechRate: 0.5, pitch: 1.2),
    'history': BookVoiceProfile(name: '沉稳厚重', speechRate: 0.4, pitch: 0.9),
    'poetry': BookVoiceProfile(name: '柔和有韵', speechRate: 0.35, pitch: 1.1),
    'philosophy': BookVoiceProfile(name: '深邃思辨', speechRate: 0.4, pitch: 1.0),
    'default': BookVoiceProfile(name: '默认', speechRate: 0.5, pitch: 1.0),
  };

  /// 分类关键词映射表
  ///
  /// 每个分类对应一组中英文关键词，用于从书籍元数据中匹配。
  static const Map<String, List<String>> _categoryKeywords = {
    'literature': [
      '小说',
      '文学',
      '散文',
      '随笔',
      'fiction',
      'novel',
      'literature',
      '故事',
      '纪实',
    ],
    'technical': [
      '技术',
      '编程',
      '计算机',
      '开发',
      '算法',
      'technical',
      'programming',
      'computer',
      'software',
      '工程',
      '数学',
      '科学',
    ],
    'children': ['儿童', '童话', '绘本', '少儿', 'children', 'fairy', '寓言'],
    'history': ['历史', '传记', '纪传', 'history', 'biography', '战争', '古代', '近代'],
    'poetry': ['诗', '诗歌', '词', '诗集', 'poetry', 'poem', '韵文'],
    'philosophy': ['哲学', '思想', '伦理', 'philosophy', '心理', 'psychology', '存在主义'],
  };

  /// 根据书籍元数据匹配最佳语音配置
  ///
  /// 将 [category]、[description]、[title] 拼接后进行关键词匹配。
  /// 所有参数均可为空，全部为空时返回默认配置。
  /// 匹配优先级：按 _categoryKeywords 中的定义顺序，首个命中即返回。
  static BookVoiceProfile matchProfile({
    String? category,
    String? description,
    String? title,
  }) {
    final text = '${category ?? ''} ${description ?? ''} ${title ?? ''}'
        .toLowerCase();

    // 空文本直接返回默认
    if (text.trim().isEmpty) {
      return profiles['default']!;
    }

    for (final entry in _categoryKeywords.entries) {
      for (final keyword in entry.value) {
        if (text.contains(keyword.toLowerCase())) {
          return profiles[entry.key]!;
        }
      }
    }

    return profiles['default']!;
  }

  /// 获取所有可用的预定义配置（不含 default）
  ///
  /// 用于设置界面手动选择音色时展示列表。
  static List<BookVoiceProfile> get availableProfiles {
    return profiles.entries
        .where((e) => e.key != 'default')
        .map((e) => e.value)
        .toList();
  }
}
