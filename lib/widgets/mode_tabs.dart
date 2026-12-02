import 'package:flutter/material.dart';

import '../models/models.dart';
import '../theme/app_theme.dart';
import '../theme/mode_palette.dart';
import '../utils/time_utils.dart';

/// 计时页顶部的「专注 / 短休 / 长休」切换
class ModeTabs extends StatelessWidget {
  const ModeTabs({super.key, required this.current, required this.onChanged});

  final TimerMode current;
  final ValueChanged<TimerMode> onChanged;

  @override
  Widget build(BuildContext context) {
    final palette = PaletteScope.of(context).palette;

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: palette.border, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final mode in TimerMode.values)
            _TabButton(
              label: ModeMeta.of(mode).shortLabel,
              active: mode == current,
              palette: palette,
              onTap: () => onChanged(mode),
            ),
        ],
      ),
    );
  }
}

class _TabButton extends StatelessWidget {
  const _TabButton({
    required this.label,
    required this.active,
    required this.palette,
    required this.onTap,
  });

  final String label;
  final bool active;
  final Palette palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: AppMetrics.fast,
        curve: AppMetrics.easeOutCurve,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 9),
        decoration: BoxDecoration(
          color: active ? palette.glassButtonActive : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: active ? palette.glassButtonBorder : Colors.transparent,
            width: 1,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: active ? FontWeight.w600 : FontWeight.w500,
            color: active ? palette.text : palette.textDim,
            letterSpacing: 0.2,
          ),
        ),
      ),
    );
  }
}

/// 底部导航
class BottomNav extends StatelessWidget {
  const BottomNav({
    super.key,
    required this.current,
    required this.onChanged,
  });

  final AppTab current;
  final ValueChanged<AppTab> onChanged;

  static const _items = [
    (tab: AppTab.timer, label: '计时', icon: Icons.timer_outlined),
    (tab: AppTab.tasks, label: '任务', icon: Icons.checklist_rounded),
    (tab: AppTab.stats, label: '统计', icon: Icons.bar_chart_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    final palette = PaletteScope.of(context).palette;
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Container(
      padding: EdgeInsets.only(
        left: 18,
        right: 18,
        top: 8,
        bottom: bottomInset > 0 ? bottomInset : 12,
      ),
      decoration: BoxDecoration(
        // 用渐变淡出代替纯色块，避免在极光背景上切出一条生硬的黑色横带
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            palette.background.withValues(alpha: 0),
            palette.background.withValues(alpha: 0.72),
            palette.background.withValues(alpha: 0.96),
          ],
          stops: const [0.0, 0.45, 1.0],
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          for (final item in _items)
            _NavButton(
              label: item.label,
              icon: item.icon,
              active: item.tab == current,
              palette: palette,
              onTap: () => onChanged(item.tab),
            ),
        ],
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({
    required this.label,
    required this.icon,
    required this.active,
    required this.palette,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool active;
  final Palette palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = active ? palette.accent : palette.textDim;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox(
        width: 84,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedContainer(
              duration: AppMetrics.fast,
              curve: AppMetrics.springCurve,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: active
                    ? palette.accent.withValues(alpha: 0.14)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Icon(icon, size: 21, color: color),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                color: color,
                letterSpacing: 0.2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
