/// 个人中心页面
///
/// 展示用户信息、阅读统计和设置入口。
/// 主题切换连接 themeModeProvider，点击弹出选择弹窗。
/// 从主页右上角头像按钮进入。
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../providers/theme_provider.dart';
import '../widgets/user_info_card.dart';
import '../widgets/stats_row.dart';
import '../widgets/theme_selector_dialog.dart';

/// 我的 — 阅读统计与个人设置
///
/// 布局从上到下：
/// 1. 用户信息卡（头像 + 昵称 + 签名）
/// 2. 阅读数据行（3 个指标并排）
/// 3. 功能列表（主题切换、阅读偏好、数据同步、关于）
/// 4. 版本号
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('我的')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // 用户信息
          const UserInfoCard(),
          const SizedBox(height: 12),
          // 阅读数据
          const StatsRow(),
          const SizedBox(height: 16),
          // 功能列表
          Card(
            child: Column(
              children: [
                _SettingsTile(
                  icon: Icons.palette_outlined,
                  title: '外观设置',
                  subtitle: _themeModeName(ref.watch(themeModeProvider)),
                  onTap: () => showThemeSelectorDialog(context),
                ),
                _SettingsTile(
                  icon: Icons.tune_outlined,
                  title: '阅读偏好',
                  onTap: () {
                    // 后续实现
                  },
                ),
                _SettingsTile(
                  icon: Icons.cloud_sync_outlined,
                  title: '数据同步',
                  subtitle: '离线模式',
                  onTap: () {
                    // 后续实现
                  },
                ),
                _SettingsTile(
                  icon: Icons.info_outline,
                  title: '关于 AI-Reader',
                  showDivider: false,
                  onTap: () {
                    // 后续实现
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),
          // 版本号
          Center(
            child: Text(
              'v0.1.0',
              style: theme.textTheme.labelSmall?.copyWith(
                color: colorScheme.onSurface.withValues(alpha: 0.3),
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  /// 将主题模式枚举转换为中文名称
  String _themeModeName(AppThemeMode mode) {
    switch (mode) {
      case AppThemeMode.system:
        return '跟随系统';
      case AppThemeMode.light:
        return '浅色模式';
      case AppThemeMode.dark:
        return '深色模式';
      case AppThemeMode.eink:
        return '墨水屏模式';
    }
  }
}

/// 设置项 Tile — 带图标、标题、可选副标题和分割线
class _SettingsTile extends StatelessWidget {
  const _SettingsTile({
    required this.icon,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.showDivider = true,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      children: [
        ListTile(
          leading: Icon(icon),
          title: Text(title, style: theme.textTheme.bodyLarge),
          subtitle: subtitle != null
              ? Text(
                  subtitle!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: Theme.of(
                      context,
                    ).colorScheme.onSurface.withValues(alpha: 0.5),
                  ),
                )
              : null,
          trailing: const Icon(Icons.chevron_right),
          onTap: onTap,
        ),
        if (showDivider) const Divider(height: 1, indent: 56),
      ],
    );
  }
}
