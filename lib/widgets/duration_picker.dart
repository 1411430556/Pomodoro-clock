import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../models/models.dart';
import '../theme/app_theme.dart';
import '../theme/mode_palette.dart';
import '../utils/time_utils.dart';

/// 主界面调时弹层：分钟 + 秒两列滚轮。
///
/// 只负责收集数值，写回设置由调用方处理。
class DurationPickerSheet extends StatefulWidget {
  const DurationPickerSheet({
    super.key,
    required this.mode,
    required this.palette,
    required this.initialMinutes,
    required this.initialSeconds,
  });

  final TimerMode mode;
  final Palette palette;
  final int initialMinutes;
  final int initialSeconds;

  @override
  State<DurationPickerSheet> createState() => _DurationPickerSheetState();
}

class _DurationPickerSheetState extends State<DurationPickerSheet> {
  late final FixedExtentScrollController _minuteController;
  late final FixedExtentScrollController _secondController;
  late int _minutes;
  late int _seconds;

  int get _maxMinutes => Settings.maxMinutesFor(widget.mode);

  @override
  void initState() {
    super.initState();
    _minutes = widget.initialMinutes.clamp(0, _maxMinutes);
    _seconds = widget.initialSeconds.clamp(0, 59);
    _minuteController = FixedExtentScrollController(initialItem: _minutes);
    _secondController = FixedExtentScrollController(initialItem: _seconds);
  }

  @override
  void dispose() {
    _minuteController.dispose();
    _secondController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = widget.palette;
    final isDark = palette.isDark;
    final total = _minutes * 60 + _seconds;
    final canConfirm = total > 0;

    // surface2 是半透明的，直接用会让背后的计时页透出来，这里压到不透明
    final sheetColor = Color.alphaBlend(palette.surface2, palette.background);

    return Container(
      decoration: BoxDecoration(
        color: sheetColor,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppMetrics.radiusLg),
        ),
        border: Border(top: BorderSide(color: palette.border, width: 1)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 10),
            Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: palette.borderStrong,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 16, 22, 4),
              child: Row(
                children: [
                  Text(
                    '调整${ModeMeta.of(widget.mode).label}时长',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: palette.text,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${_minutes.toString().padLeft(2, '0')}:'
                    '${_seconds.toString().padLeft(2, '0')}',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: palette.accent,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(
              height: 208,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // 选中行的底色，让中间那一格有明确的落点
                  Container(
                    height: 46,
                    margin: const EdgeInsets.symmetric(horizontal: 46),
                    decoration: BoxDecoration(
                      color: palette.accent.withValues(alpha: isDark ? 0.14 : 0.12),
                      borderRadius: BorderRadius.circular(AppMetrics.radiusSm),
                      border: Border.all(
                        color: palette.accent.withValues(alpha: 0.34),
                        width: 1,
                      ),
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _WheelColumn(
                        controller: _minuteController,
                        count: _maxMinutes + 1,
                        value: _minutes,
                        suffix: '分',
                        palette: palette,
                        onChanged: (v) => setState(() => _minutes = v),
                      ),
                      const SizedBox(width: 8),
                      _WheelColumn(
                        controller: _secondController,
                        count: 60,
                        value: _seconds,
                        suffix: '秒',
                        palette: palette,
                        onChanged: (v) => setState(() => _seconds = v),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 8, 22, 18),
              child: Row(
                children: [
                  Expanded(
                    child: _SheetButton(
                      label: '取消',
                      palette: palette,
                      filled: false,
                      onTap: () => Navigator.of(context).pop(),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _SheetButton(
                      label: '确定',
                      palette: palette,
                      filled: true,
                      enabled: canConfirm,
                      onTap: canConfirm
                          ? () => Navigator.of(context).pop(
                              DurationResult(_minutes, _seconds),
                            )
                          : null,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 弹层返回值
class DurationResult {
  const DurationResult(this.minutes, this.seconds);

  final int minutes;
  final int seconds;
}

class _WheelColumn extends StatelessWidget {
  const _WheelColumn({
    required this.controller,
    required this.count,
    required this.value,
    required this.suffix,
    required this.palette,
    required this.onChanged,
  });

  final FixedExtentScrollController controller;
  final int count;
  final int value;
  final String suffix;
  final Palette palette;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 108,
      child: CupertinoPicker.builder(
        scrollController: controller,
        itemExtent: 46,
        diameterRatio: 1.6,
        squeeze: 1.06,
        useMagnifier: true,
        magnification: 1.14,
        backgroundColor: Colors.transparent,
        selectionOverlay: const SizedBox.shrink(),
        onSelectedItemChanged: onChanged,
        childCount: count,
        itemBuilder: (context, index) {
          final selected = index == value;
          return Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  index.toString().padLeft(2, '0'),
                  style: TextStyle(
                    fontSize: selected ? 26 : 22,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                    color: selected ? palette.text : palette.textFaint,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(width: 3),
                Text(
                  suffix,
                  style: TextStyle(
                    fontSize: 11.5,
                    color: selected ? palette.textDim : palette.textFaint,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _SheetButton extends StatelessWidget {
  const _SheetButton({
    required this.label,
    required this.palette,
    required this.filled,
    required this.onTap,
    this.enabled = true,
  });

  final String label;
  final Palette palette;
  final bool filled;
  final bool enabled;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final effective = enabled ? onTap : null;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: effective,
      child: Container(
        height: 46,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          gradient: filled && enabled
              ? LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    palette.a1.withValues(alpha: 0.95),
                    palette.a2.withValues(alpha: 0.9),
                  ],
                )
              : null,
          color: filled ? null : palette.surface,
          borderRadius: BorderRadius.circular(AppMetrics.radiusMd),
          border: Border.all(
            color: filled ? Colors.transparent : palette.border,
            width: 1,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: filled
                ? (enabled ? Colors.white : Colors.white.withValues(alpha: 0.5))
                : palette.textDim,
          ),
        ),
      ),
    );
  }
}
