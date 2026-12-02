import 'package:flutter/material.dart';

import '../state/stats_controller.dart';
import '../theme/app_theme.dart';
import '../theme/mode_palette.dart';
import '../utils/time_utils.dart';
import '../widgets/glass_card.dart';

/// 统计页
class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key, required this.stats});

  final StatsController stats;

  @override
  Widget build(BuildContext context) {
    final palette = PaletteScope.of(context).palette;
    final week = stats.lastWeek;
    final totalMinutes = week.fold<int>(0, (sum, day) => sum + day.minutes);
    final totalCount = week.fold<int>(0, (sum, day) => sum + day.count);
    final peak = week.fold<int>(0, (m, d) => d.minutes > m ? d.minutes : m);
    final recent = stats.recent();

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(22, 16, 22, 24),
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '统计',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w700,
                  color: palette.text,
                  letterSpacing: -0.4,
                ),
              ),
              const SizedBox(width: 8),
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  '近 7 天',
                  style: TextStyle(fontSize: 12, color: palette.textFaint),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),

          // 今日概览
          GlassCard(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      '今日专注',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: palette.textDim,
                        letterSpacing: 1,
                      ),
                    ),
                    const Spacer(),
                    if (stats.streak > 0)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: palette.accent.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '连续 ${stats.streak} 天',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: palette.accent,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      '${stats.todayMinutes}',
                      style: TextStyle(
                        fontSize: 46,
                        height: 1,
                        fontWeight: FontWeight.w300,
                        color: palette.text,
                        letterSpacing: -1.5,
                        fontFeatures: const [
                          FontFeature.tabularFigures(),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Text(
                        '分钟',
                        style: TextStyle(
                          fontSize: 13,
                          color: palette.textFaint,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    _Metric(
                      label: '番茄数',
                      value: '${stats.todayCount}',
                      palette: palette,
                    ),
                    _Divider(palette: palette),
                    _Metric(
                      label: '本周合计',
                      value: '$totalMinutes',
                      unit: '分',
                      palette: palette,
                    ),
                    _Divider(palette: palette),
                    _Metric(
                      label: '单日最高',
                      value: '$peak',
                      unit: '分',
                      palette: palette,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // 近七天柱状图
          GlassCard(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '近 7 天',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: palette.textDim,
                    letterSpacing: 0.6,
                  ),
                ),
                const SizedBox(height: 16),
                if (totalCount == 0)
                  _ChartEmpty(palette: palette)
                else
                  SizedBox(
                    height: 128,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        for (var i = 0; i < week.length; i++)
                          Expanded(
                            child: _Bar(
                              minutes: week[i].minutes,
                              peak: peak,
                              label: weekdayShort(week[i].date),
                              isToday: week[i].date == stats.todayKey,
                              palette: palette,
                              index: i,
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // 最近完成
          GlassCard(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '最近完成',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: palette.textDim,
                    letterSpacing: 0.6,
                  ),
                ),
                const SizedBox(height: 8),
                if (recent.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    child: Center(
                      child: Text(
                        '还没有完成记录',
                        style: TextStyle(
                          fontSize: 12,
                          color: palette.textFaint,
                        ),
                      ),
                    ),
                  )
                else
                  for (final record in recent)
                    _HistoryRow(record: record, palette: palette),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({
    required this.label,
    required this.value,
    required this.palette,
    this.unit,
  });

  final String label;
  final String value;
  final String? unit;
  final Palette palette;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                value,
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w600,
                  color: palette.text,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              if (unit != null)
                Text(
                  ' $unit',
                  style: TextStyle(fontSize: 10.5, color: palette.textFaint),
                ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            label,
            style: TextStyle(fontSize: 10.5, color: palette.textFaint),
          ),
        ],
      ),
    );
  }
}

class _Divider extends StatelessWidget {
  const _Divider({required this.palette});

  final Palette palette;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 26,
      margin: const EdgeInsets.symmetric(horizontal: 10),
      color: palette.border,
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({
    required this.minutes,
    required this.peak,
    required this.label,
    required this.isToday,
    required this.palette,
    required this.index,
  });

  final int minutes;
  final int peak;
  final String label;
  final bool isToday;
  final Palette palette;
  final int index;

  @override
  Widget build(BuildContext context) {
    final ratio = peak <= 0 ? 0.0 : minutes / peak;

    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Expanded(
          child: Align(
            alignment: Alignment.bottomCenter,
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: ratio),
              duration: Duration(milliseconds: 620 + index * 45),
              curve: const Cubic(0.22, 1, 0.36, 1),
              builder: (context, value, _) {
                return Container(
                  width: 22,
                  height: (112 * value).clamp(minutes > 0 ? 6.0 : 0.0, 112.0),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(7),
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [
                        palette.a1.withValues(alpha: isToday ? 0.95 : 0.7),
                        palette.a2.withValues(alpha: isToday ? 0.85 : 0.55),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: isToday ? FontWeight.w700 : FontWeight.w500,
            color: isToday ? palette.text : palette.textFaint,
          ),
        ),
      ],
    );
  }
}

class _ChartEmpty extends StatelessWidget {
  const _ChartEmpty({required this.palette});

  final Palette palette;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 118,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.local_florist_outlined,
              size: 26,
              color: palette.textFaint,
            ),
            const SizedBox(height: 9),
            Text(
              '这一周还没有记录',
              style: TextStyle(fontSize: 12.5, color: palette.textFaint),
            ),
          ],
        ),
      ),
    );
  }
}

class _HistoryRow extends StatelessWidget {
  const _HistoryRow({required this.record, required this.palette});

  final dynamic record;
  final Palette palette;

  @override
  Widget build(BuildContext context) {
    final date = record.date as String;
    final at = record.at as int;
    final minutes = record.minutes as int;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: palette.accent.withValues(alpha: 0.8),
            ),
          ),
          const SizedBox(width: 10),
          Text(
            date.substring(5),
            style: TextStyle(
              fontSize: 12,
              color: palette.textDim,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            formatClock(at),
            style: TextStyle(
              fontSize: 11.5,
              color: palette.textFaint,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const Spacer(),
          Text(
            '$minutes 分钟',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: palette.textDim,
            ),
          ),
        ],
      ),
    );
  }
}
