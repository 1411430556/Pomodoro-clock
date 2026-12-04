import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/models.dart';
import '../state/settings_controller.dart';
import '../state/stats_controller.dart';
import '../state/tasks_controller.dart';
import '../state/timer_controller.dart';
import '../theme/app_theme.dart';
import '../theme/mode_palette.dart';
import '../utils/time_utils.dart';
import '../widgets/celebration.dart';
import '../widgets/duration_picker.dart';
import '../widgets/mode_tabs.dart';
import '../widgets/rolling_time.dart';
import '../widgets/timer_ring.dart';

/// 计时主页面
class TimerScreen extends StatefulWidget {
  const TimerScreen({
    super.key,
    required this.timer,
    required this.stats,
    required this.settings,
    required this.tasks,
    required this.hasUpdate,
    required this.onOpenSettings,
    required this.onOpenTasks,
  });

  final TimerController timer;
  final StatsController stats;
  final SettingsController settings;
  final TasksController tasks;

  /// 是否在设置按钮上显示"有新版本"红点
  final bool hasUpdate;
  final VoidCallback onOpenSettings;
  final VoidCallback onOpenTasks;

  @override
  State<TimerScreen> createState() => _TimerScreenState();
}

class _TimerScreenState extends State<TimerScreen> {
  int _celebrateTrigger = 0;

  TimerController get _timer => widget.timer;

  @override
  void initState() {
    super.initState();
    _timer.addFinishHandler(_handleFinish);
  }

  @override
  void dispose() {
    _timer.removeFinishHandler(_handleFinish);
    super.dispose();
  }

  void _handleFinish(FinishInfo info) {
    if (!info.wasFocus || info.skipped) return;
    setState(() => _celebrateTrigger++);
  }

  /// 点击中间的时间数字，弹出分钟/秒滚轮。
  ///
  /// 运行中不允许改时长，否则剩余时间与总时长会对不上。
  Future<void> _openDurationPicker(Palette palette) async {
    if (_timer.running) return;

    final mode = _timer.mode;
    final settings = widget.settings.settings;
    final result = await showModalBottomSheet<DurationResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.5),
      builder: (context) => DurationPickerSheet(
        mode: mode,
        palette: palette,
        initialMinutes: settings.minutesFor(mode),
        initialSeconds: settings.secondsFor(mode),
      ),
    );

    if (result == null) return;
    widget.settings.setDuration(
      mode,
      minutes: result.minutes,
      seconds: result.seconds,
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = PaletteScope.of(context).palette;
    final mode = _timer.mode;
    final meta = ModeMeta.of(mode);
    final activeTask = widget.tasks.findById(_timer.activeTaskId);
    final (minutes, seconds) = splitMs(_timer.remainingMs);

    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
            child: Row(
              children: [
                _Pill(text: '今日 ${widget.stats.todayCount}', palette: palette),
                const Spacer(),
                _RoundIcon(
                  icon: Icons.checklist_rounded,
                  palette: palette,
                  onTap: widget.onOpenTasks,
                ),
                const SizedBox(width: 8),
                _RoundIcon(
                  icon: Icons.settings_rounded,
                  palette: palette,
                  badge: widget.hasUpdate,
                  onTap: widget.onOpenSettings,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          ModeTabs(current: mode, onChanged: _timer.switchMode),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final size = math.min(
                  math.min(constraints.maxWidth - 24, 372.0),
                  constraints.maxHeight * 0.94,
                );

                return Center(
                  child: SizedBox(
                    width: size,
                    height: size,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        TimerRing(
                          progress: _timer.progress,
                          palette: palette,
                          running: _timer.running,
                          size: size,
                        ),
                        Celebration(
                          trigger: _celebrateTrigger,
                          palette: palette,
                        ),
                        _RingContent(
                          label: meta.label,
                          timeText: '${pad2(minutes)}:${pad2(seconds)}',
                          taskTitle: activeTask?.title,
                          palette: palette,
                          ringSize: size,
                          editable: !_timer.running,
                          onTapTime: () => _openDurationPicker(palette),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _RoundIcon(
                icon: Icons.refresh_rounded,
                palette: palette,
                onTap: _timer.reset,
                size: 56,
                iconSize: 22,
              ),
              const SizedBox(width: 26),
              _PrimaryButton(
                running: _timer.running,
                palette: palette,
                onTap: _timer.toggle,
              ),
              const SizedBox(width: 26),
              _RoundIcon(
                icon: Icons.skip_next_rounded,
                palette: palette,
                onTap: _timer.skip,
                size: 56,
                iconSize: 22,
              ),
            ],
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Text(
              _bottomHint(mode, meta),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                color: palette.textFaint,
                letterSpacing: 0.3,
              ),
            ),
          ),
          const SizedBox(height: 18),
        ],
      ),
    );
  }

  String _bottomHint(TimerMode mode, ModeMeta meta) {
    if (mode != TimerMode.focus) return meta.hint;
    final left = _timer.cycleLeft;
    if (left <= 0) return '这一组完成了，好好休息';
    return '再完成 $left 个番茄进入长休';
  }
}

class _RingContent extends StatelessWidget {
  const _RingContent({
    required this.label,
    required this.timeText,
    required this.taskTitle,
    required this.palette,
    required this.ringSize,
    required this.editable,
    required this.onTapTime,
  });

  final String label;
  final String timeText;
  final String? taskTitle;
  final Palette palette;
  final double ringSize;
  final bool editable;
  final VoidCallback onTapTime;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: palette.textDim,
            letterSpacing: 3,
          ),
        ),
        const SizedBox(height: 6),
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: editable ? onTapTime : null,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              RollingTime(
                text: timeText,
                color: palette.text,
                fontSize: ringSize * 0.235,
              ),
              const SizedBox(height: 6),
              // 用一个小提示替代原来没有的可发现性：未运行时告诉用户这里能点
              AnimatedOpacity(
                duration: AppMetrics.fast,
                opacity: editable ? 1 : 0,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.unfold_more_rounded,
                      size: 13,
                      color: palette.textFaint,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '点击调整时长',
                      style: TextStyle(
                        fontSize: 10.5,
                        color: palette.textFaint,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (taskTitle != null) ...[
          const SizedBox(height: 8),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: ringSize * 0.14),
            child: Text(
              taskTitle!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: palette.textFaint),
            ),
          ),
        ],
      ],
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.text, required this.palette});

  final String text;
  final Palette palette;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: palette.border, width: 1),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          color: palette.textDim,
        ),
      ),
    );
  }
}

class _RoundIcon extends StatelessWidget {
  const _RoundIcon({
    required this.icon,
    required this.palette,
    required this.onTap,
    this.size = 38,
    this.iconSize = 18,
    this.badge = false,
  });

  final IconData icon;
  final Palette palette;
  final VoidCallback onTap;
  final double size;
  final double iconSize;
  final bool badge;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: palette.surface,
          shape: BoxShape.circle,
          border: Border.all(color: palette.border, width: 1),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Icon(icon, size: iconSize, color: palette.textDim),
            if (badge)
              Positioned(
                top: 7,
                right: 7,
                child: Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: palette.accent,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _PrimaryButton extends StatelessWidget {
  const _PrimaryButton({
    required this.running,
    required this.palette,
    required this.onTap,
  });

  final bool running;
  final Palette palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: AppMetrics.fast,
        curve: AppMetrics.springCurve,
        width: 82,
        height: 82,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              palette.a1.withValues(alpha: 0.95),
              palette.a2.withValues(alpha: 0.9),
            ],
          ),
          boxShadow: [
            BoxShadow(
              color: palette.accent.withValues(alpha: 0.42),
              blurRadius: 30,
              spreadRadius: 2,
            ),
          ],
        ),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          child: Icon(
            running ? Icons.pause_rounded : Icons.play_arrow_rounded,
            key: ValueKey(running),
            size: 34,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}
