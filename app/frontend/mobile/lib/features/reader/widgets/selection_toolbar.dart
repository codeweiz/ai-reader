/// 文本选中浮动工具栏
///
/// 用户在阅读器中选中文本后弹出的自定义工具栏，
/// 提供翻译、高亮标注、添加笔记、查词/加入生词本、朗读五项操作。
/// 替代系统默认的复制/粘贴上下文菜单，作为后续 AI 功能的交互入口。
library;

import 'package:flutter/material.dart';

/// 选中文本浮动工具栏
///
/// 使用 M3 风格横向排列图标按钮，配合极简标签。
/// 通过 [AdaptiveTextSelectionToolbar] 获得平台原生的定位行为，
/// 内部使用自定义按钮替换默认的复制/全选。
///
/// [selectedText] 当前选中的文本
/// [anchors] 工具栏锚点位置（来自 SelectableRegionState）
/// [onTranslate] 翻译回调
/// [onHighlight] 高亮标注回调
/// [onNote] 添加笔记回调
/// [onVocabulary] 查词/加生词本回调
/// [onRead] 朗读回调
class SelectionToolbar extends StatelessWidget {
  const SelectionToolbar({
    super.key,
    required this.selectedText,
    required this.anchors,
    required this.onTranslate,
    required this.onHighlight,
    required this.onNote,
    required this.onVocabulary,
    required this.onRead,
  });

  final String selectedText;
  final TextSelectionToolbarAnchors anchors;
  final VoidCallback onTranslate;
  final VoidCallback onHighlight;
  final VoidCallback onNote;
  final VoidCallback onVocabulary;
  final VoidCallback onRead;

  @override
  Widget build(BuildContext context) {
    // 将自定义操作包装为 ContextMenuButtonItem，
    // 交给 AdaptiveTextSelectionToolbar 处理定位和平台适配
    final buttonItems = <ContextMenuButtonItem>[
      ContextMenuButtonItem(label: '翻译', onPressed: onTranslate),
      ContextMenuButtonItem(label: '高亮', onPressed: onHighlight),
      ContextMenuButtonItem(label: '笔记', onPressed: onNote),
      ContextMenuButtonItem(label: '查词', onPressed: onVocabulary),
      ContextMenuButtonItem(label: '朗读', onPressed: onRead),
    ];

    return AdaptiveTextSelectionToolbar(
      anchors: anchors,
      children: buttonItems.map((item) {
        return _ToolbarButton(
          icon: _iconForLabel(item.label!),
          label: item.label!,
          onPressed: item.onPressed!,
        );
      }).toList(),
    );
  }

  /// 根据标签返回对应的图标
  IconData _iconForLabel(String label) {
    return switch (label) {
      '翻译' => Icons.translate,
      '高亮' => Icons.highlight,
      '笔记' => Icons.edit_note,
      '查词' => Icons.spellcheck,
      '朗读' => Icons.volume_up,
      _ => Icons.more_horiz,
    };
  }
}

/// 工具栏单个按钮
///
/// 垂直布局：图标 + 标签，紧凑排列。
/// 使用 M3 ColorScheme 取色，不硬编码。
class _ToolbarButton extends StatelessWidget {
  const _ToolbarButton({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 20, color: colorScheme.onSurface),
              const SizedBox(height: 2),
              Text(
                label,
                style: textTheme.labelSmall?.copyWith(
                  color: colorScheme.onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
