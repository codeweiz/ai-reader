/// 主题切换弹窗
///
/// 底部弹出 M3 风格的主题模式选择器。
/// 支持四种模式：跟随系统、浅色、深色、墨水屏。
/// 选择后立即应用，通过 Riverpod 通知全局。
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../providers/theme_provider.dart';

/// 显示主题选择弹窗
void showThemeSelectorDialog(BuildContext context) {
  showModalBottomSheet(
    context: context,
    showDragHandle: true,
    builder: (_) => const ThemeSelectorDialog(),
  );
}

/// 主题选择器 — 底部弹窗内容
class ThemeSelectorDialog extends ConsumerWidget {
  const ThemeSelectorDialog({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final currentMode = ref.watch(themeModeProvider);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Text('选择主题', style: theme.textTheme.titleMedium),
            ),
            const SizedBox(height: 8),
            _ThemeOption(
              icon: Icons.brightness_auto_outlined,
              title: '跟随系统',
              subtitle: '自动切换浅色/深色',
              mode: AppThemeMode.system,
              currentMode: currentMode,
              onTap: () => _selectTheme(ref, context, AppThemeMode.system),
            ),
            _ThemeOption(
              icon: Icons.light_mode_outlined,
              title: '浅色模式',
              subtitle: '明亮清爽，适合日间阅读',
              mode: AppThemeMode.light,
              currentMode: currentMode,
              onTap: () => _selectTheme(ref, context, AppThemeMode.light),
            ),
            _ThemeOption(
              icon: Icons.dark_mode_outlined,
              title: '深色模式',
              subtitle: '护眼暗色，适合夜间阅读',
              mode: AppThemeMode.dark,
              currentMode: currentMode,
              onTap: () => _selectTheme(ref, context, AppThemeMode.dark),
            ),
            _ThemeOption(
              icon: Icons.chrome_reader_mode_outlined,
              title: '墨水屏模式',
              subtitle: '纯黑白高对比，适合 E-Ink 设备',
              mode: AppThemeMode.eink,
              currentMode: currentMode,
              onTap: () => _selectTheme(ref, context, AppThemeMode.eink),
            ),
          ],
        ),
      ),
    );
  }

  void _selectTheme(WidgetRef ref, BuildContext context, AppThemeMode mode) {
    ref.read(themeModeProvider.notifier).state = mode;
    Navigator.of(context).pop();
  }
}

/// 单个主题选项
class _ThemeOption extends StatelessWidget {
  const _ThemeOption({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.mode,
    required this.currentMode,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final AppThemeMode mode;
  final AppThemeMode currentMode;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isSelected = mode == currentMode;

    return ListTile(
      leading: Icon(icon, color: isSelected ? colorScheme.primary : null),
      title: Text(title),
      subtitle: Text(subtitle),
      trailing: isSelected
          ? Icon(Icons.check_circle, color: colorScheme.primary)
          : null,
      onTap: onTap,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    );
  }
}
