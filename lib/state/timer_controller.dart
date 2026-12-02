import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../models/models.dart';
import 'settings_controller.dart';
import 'stats_controller.dart';
import 'tasks_controller.dart';

/// 计时核心。
///
/// 用 `Timer.periodic` 每 100ms 同步一次剩余时间（对应原 Web 版的 SYNC_INTERVAL），
/// 10fps 配合进度环的补间动画肉眼看不出差别，又不会每帧重建整棵子树。
class TimerController extends ChangeNotifier {
  TimerController({
    required SettingsController settings,
    required StatsController stats,
    required TasksController tasks,
  }) : _settings = settings,
       _stats = stats,
       _tasks = tasks {
    _totalMs = _durationOf(_mode);
    _remainingMs = _totalMs;
  }

  static const int syncIntervalMs = 100;

  final SettingsController _settings;
  final StatsController _stats;
  final TasksController _tasks;

  final List<void Function(FinishInfo)> _finishHandlers = [];

  TimerMode _mode = TimerMode.focus;
  int _totalMs = 25 * 60 * 1000;
  int _remainingMs = 25 * 60 * 1000;
  int? _endAt;
  int _completedFocus = 0;
  String? _activeTaskId;

  Timer? _ticker;
  int _lastSyncAt = 0;

  TimerMode get mode => _mode;
  int get totalMs => _totalMs;
  int get remainingMs => _remainingMs;
  int? get endAt => _endAt;
  bool get running => _endAt != null;
  int get completedFocus => _completedFocus;
  String? get activeTaskId => _activeTaskId;

  /// 进度 0..1
  double get progress {
    if (_totalMs <= 0) return 0;
    final value = 1 - _remainingMs / _totalMs;
    return value.clamp(0.0, 1.0);
  }

  /// 本组长休前的剩余番茄数
  int get cycleLeft {
    final done = _completedFocus % _settings.settings.longEvery;
    return _settings.settings.longEvery - done;
  }

  /// 订阅阶段结束事件
  void addFinishHandler(void Function(FinishInfo) handler) {
    _finishHandlers.add(handler);
  }

  void removeFinishHandler(void Function(FinishInfo) handler) {
    _finishHandlers.remove(handler);
  }

  int _durationOf(TimerMode mode) =>
      _settings.settings.durationFor(mode).inMilliseconds;

  TimerMode _nextModeAfter(TimerMode finished, int focusCount) {
    if (finished != TimerMode.focus) return TimerMode.focus;
    return focusCount % _settings.settings.longEvery == 0
        ? TimerMode.longBreak
        : TimerMode.shortBreak;
  }

  void start() {
    if (_endAt != null) return;
    final remaining = _remainingMs > 0 ? _remainingMs : _totalMs;
    _remainingMs = remaining;
    _endAt = DateTime.now().millisecondsSinceEpoch + remaining;
    _lastSyncAt = 0;
    _startTicker();
    notifyListeners();
  }

  void pause() {
    if (_endAt == null) return;
    _remainingMs = math.max(0, _endAt! - DateTime.now().millisecondsSinceEpoch);
    _endAt = null;
    _stopTicker();
    notifyListeners();
  }

  void toggle() => _endAt == null ? start() : pause();

  void reset() {
    _totalMs = _durationOf(_mode);
    _remainingMs = _totalMs;
    _endAt = null;
    _lastSyncAt = 0;
    _stopTicker();
    notifyListeners();
  }

  void switchMode(TimerMode next) {
    _mode = next;
    _totalMs = _durationOf(next);
    _remainingMs = _totalMs;
    _endAt = null;
    _lastSyncAt = 0;
    _stopTicker();
    notifyListeners();
  }

  void skip() {
    _totalMs = _durationOf(_mode);
    _remainingMs = _totalMs;
    _endAt = null;
    _lastSyncAt = 0;
    _stopTicker();
    finish(skipped: true);
  }

  void setActiveTask(String? id) {
    _activeTaskId = id;
    notifyListeners();
  }

  /// 设置里的时长变化后调用。
  ///
  /// 未在跑且当前模式的时长确实变了才重置，避免改主题/音效时把计时打回原点。
  /// 运行中不打断，等这一轮结束再自然生效。
  void refreshDuration() {
    if (_endAt != null) return;
    final next = _durationOf(_mode);
    if (next == _totalMs) return;
    _totalMs = next;
    _remainingMs = _totalMs;
    _lastSyncAt = 0;
    _stopTicker();
    notifyListeners();
  }

  /// 推进到下一阶段
  ///
  /// [skipped] 表示用户点了跳过：不记统计、不算完成、不放庆祝。
  /// 跳过专注时固定进短休息，否则 focusCount 没加会命中 % longEvery == 0 错误进长休。
  void finish({bool skipped = false}) {
    final finished = _mode;
    final minutes = (_totalMs / 60000).round();
    final wasFocus = finished == TimerMode.focus;
    final counts = wasFocus && !skipped;

    var focusCount = _completedFocus;
    if (counts) {
      focusCount += 1;
      _stats.push(
        SessionRecord(
          date: _stats.todayKey,
          at: DateTime.now().millisecondsSinceEpoch,
          mode: finished,
          taskId: _activeTaskId,
          minutes: minutes,
        ),
      );
      if (_activeTaskId != null) {
        _tasks.bump(_activeTaskId!);
      }
    }

    final next = skipped && wasFocus
        ? TimerMode.shortBreak
        : _nextModeAfter(finished, focusCount);
    final total = _durationOf(next);
    final autoStart = wasFocus
        ? _settings.settings.autoStartBreak
        : _settings.settings.autoStartFocus;

    _mode = next;
    _totalMs = total;
    _remainingMs = total;
    _endAt = autoStart
        ? DateTime.now().millisecondsSinceEpoch + total
        : null;
    _completedFocus = focusCount;
    _lastSyncAt = 0;

    if (autoStart) {
      _startTicker();
    } else {
      _stopTicker();
    }

    notifyListeners();

    final info = FinishInfo(
      finished: finished,
      next: next,
      minutes: minutes,
      wasFocus: wasFocus,
      skipped: skipped,
    );
    for (final handler in List.of(_finishHandlers)) {
      handler(info);
    }
  }

  void _startTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(
      const Duration(milliseconds: syncIntervalMs),
      (_) => _tick(),
    );
  }

  void _stopTicker() {
    _ticker?.cancel();
    _ticker = null;
  }

  void _tick() {
    if (_endAt == null) {
      _stopTicker();
      return;
    }
    final now = DateTime.now().millisecondsSinceEpoch;
    final remaining = _endAt! - now;

    if (remaining <= 0) {
      _remainingMs = 0;
      _lastSyncAt = 0;
      _stopTicker();
      notifyListeners();
      finish();
      return;
    }

    if (now - _lastSyncAt < syncIntervalMs) return;
    _lastSyncAt = now;
    _remainingMs = remaining;
    notifyListeners();
  }

  /// 切后台回来后按真实时间补算，避免关闭期间「偷时间」
  void resyncAfterResume() {
    if (_endAt == null) return;
    final remaining = _endAt! - DateTime.now().millisecondsSinceEpoch;
    if (remaining <= 0) {
      _remainingMs = 0;
      _lastSyncAt = 0;
      _stopTicker();
      notifyListeners();
      finish();
      return;
    }
    _remainingMs = remaining;
    notifyListeners();
    _startTicker();
  }

  @override
  void dispose() {
    _stopTicker();
    super.dispose();
  }
}
