/// 我的页面
///
/// 展示阅读统计、AI 画像、设置入口和插件管理。
/// 从主页右上角头像按钮进入。
library;

import 'package:flutter/material.dart';

/// 我的 — 阅读统计与个人设置
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('我的')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // 用户头像和阅读概览
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 32,
                    backgroundColor: colorScheme.primaryContainer,
                    child: Icon(
                      Icons.person_outline,
                      size: 32,
                      color: colorScheme.onPrimaryContainer,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('阅读者', style: theme.textTheme.titleMedium),
                        const SizedBox(height: 4),
                        Text(
                          '每一本书都是一段旅程',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurface.withValues(alpha: 0.6),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          // 设置列表占位
          Card(
            child: Column(
              children: [
                _SettingsTile(
                  icon: Icons.palette_outlined,
                  title: '主题设置',
                  onTap: () {
                    // 后续实现：主题切换
                  },
                ),
                _SettingsTile(
                  icon: Icons.extension_outlined,
                  title: '插件管理',
                  onTap: () {
                    // 后续实现：插件管理
                  },
                ),
                _SettingsTile(
                  icon: Icons.cloud_sync_outlined,
                  title: '同步设置',
                  onTap: () {
                    // 后续实现：同步设置
                  },
                ),
                _SettingsTile(
                  icon: Icons.info_outline,
                  title: '关于 AI-Reader',
                  showDivider: false,
                  onTap: () {
                    // 后续实现：关于页面
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 设置项 Tile
class _SettingsTile extends StatelessWidget {
  const _SettingsTile({
    required this.icon,
    required this.title,
    required this.onTap,
    this.showDivider = true,
  });

  final IconData icon;
  final String title;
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
          trailing: const Icon(Icons.chevron_right),
          onTap: onTap,
        ),
        if (showDivider) const Divider(height: 1, indent: 56),
      ],
    );
  }
}
