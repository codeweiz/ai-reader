/// 音色选择面板
///
/// BottomSheet 列出所有可用音色，当前选中的高亮显示。
/// 用户可以为当前书籍选择专属音色，也可以设为全局默认。
/// 设计风格：M3 圆角底部弹出，温暖的选择体验。
library;

import 'package:flutter/material.dart';

import '../../../services/voice_profile_matcher.dart';

/// 音色选择面板 — 让用户手动挑选朗读音色
///
/// 展示所有预定义音色配置，当前选中项带勾号高亮。
/// 支持"为这本书设置"和"设为默认"两种操作。
///
/// 使用方式：
/// ```dart
/// showModalBottomSheet(
///   context: context,
///   builder: (_) => VoiceSelectorSheet(
///     profiles: VoiceProfileMatcher.profiles,
///     selectedKey: currentKey,
///     onSelect: (key) => handleSelect(key),
///   ),
/// );
/// ```
class VoiceSelectorSheet extends StatelessWidget {
  const VoiceSelectorSheet({
    super.key,
    required this.profiles,
    required this.selectedKey,
    required this.onSelect,
    this.onSetGlobalDefault,
  });

  /// 所有可用音色配置（key → profile）
  final Map<String, BookVoiceProfile> profiles;

  /// 当前选中的 profile key（null 表示无偏好/自动匹配）
  final String? selectedKey;

  /// 选中某个音色时的回调
  final void Function(String key) onSelect;

  /// 设为全局默认的回调（可选，提供时显示"设为默认"按钮）
  final void Function(String key)? onSetGlobalDefault;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    // 过滤掉 'default' key，只展示有意义的音色
    final displayProfiles = profiles.entries
        .where((e) => e.key != 'default')
        .toList();

    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 拖动指示条
          Center(
            child: Container(
              margin: const EdgeInsets.only(top: 12),
              width: 32,
              height: 4,
              decoration: BoxDecoration(
                color: colorScheme.onSurfaceVariant.withValues(alpha: 0.4),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          // 标题
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 4),
            child: Text(
              '选择朗读音色',
              style: theme.textTheme.titleMedium?.copyWith(
                color: colorScheme.onSurface,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
            child: Text(
              '每本书可以有自己的声音',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          const Divider(height: 1),
          // 音色列表
          ...displayProfiles.map((entry) {
            final isSelected = entry.key == selectedKey;
            return _VoiceOption(
              profileKey: entry.key,
              profile: entry.value,
              isSelected: isSelected,
              onTap: () {
                onSelect(entry.key);
                Navigator.of(context).pop();
              },
              onSetDefault: onSetGlobalDefault != null
                  ? () {
                      onSetGlobalDefault!(entry.key);
                      Navigator.of(context).pop();
                    }
                  : null,
            );
          }),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

/// 音色选项行
class _VoiceOption extends StatelessWidget {
  const _VoiceOption({
    required this.profileKey,
    required this.profile,
    required this.isSelected,
    required this.onTap,
    this.onSetDefault,
  });

  final String profileKey;
  final BookVoiceProfile profile;
  final bool isSelected;
  final VoidCallback onTap;
  final VoidCallback? onSetDefault;

  /// 根据 key 返回描述文字
  String _description() {
    switch (profileKey) {
      case 'literature':
        return '语速舒缓，适合小说散文';
      case 'technical':
        return '语速清晰，适合技术书籍';
      case 'children':
        return '语调活泼，适合童话绘本';
      case 'history':
        return '语调沉稳，适合历史传记';
      case 'poetry':
        return '语速慢，有韵律感';
      case 'philosophy':
        return '语速缓慢，适合思辨类';
      default:
        return '语速 ${profile.speechRate}，音调 ${profile.pitch}';
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        child: Row(
          children: [
            // 选中指示圆点
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: isSelected
                    ? colorScheme.primaryContainer
                    : colorScheme.surfaceContainerHighest,
                shape: BoxShape.circle,
              ),
              child: Icon(
                isSelected ? Icons.check_rounded : Icons.record_voice_over,
                size: 20,
                color: isSelected
                    ? colorScheme.onPrimaryContainer
                    : colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(width: 16),
            // 名称和描述
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    profile.name,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: isSelected
                          ? colorScheme.primary
                          : colorScheme.onSurface,
                      fontWeight: isSelected
                          ? FontWeight.w600
                          : FontWeight.normal,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _description(),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            // 设为默认按钮
            if (onSetDefault != null && isSelected)
              TextButton(
                onPressed: onSetDefault,
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                ),
                child: const Text('设为默认'),
              ),
          ],
        ),
      ),
    );
  }
}
