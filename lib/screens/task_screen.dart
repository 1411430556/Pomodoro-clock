import 'package:flutter/material.dart';

import '../models/models.dart';
import '../state/tasks_controller.dart';
import '../state/timer_controller.dart';
import '../theme/app_theme.dart';
import '../theme/mode_palette.dart';
import '../widgets/glass_card.dart';

/// 任务清单页
class TaskScreen extends StatefulWidget {
  const TaskScreen({
    super.key,
    required this.tasks,
    required this.timer,
    required this.onToast,
  });

  final TasksController tasks;
  final TimerController timer;
  final ValueChanged<String> onToast;

  @override
  State<TaskScreen> createState() => _TaskScreenState();
}

class _TaskScreenState extends State<TaskScreen> {
  final _controller = TextEditingController();
  final _focus = FocusNode();
  bool _canSubmit = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(() {
      final next = _controller.text.trim().isNotEmpty;
      if (next != _canSubmit) setState(() => _canSubmit = next);
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _submit() {
    final title = _controller.text.trim();
    if (title.isEmpty) return;
    final id = widget.tasks.add(title);
    widget.timer.setActiveTask(id);
    _controller.clear();
    _focus.unfocus();
  }

  @override
  Widget build(BuildContext context) {
    final palette = PaletteScope.of(context).palette;
    final pending = widget.tasks.pending;
    final done = widget.tasks.done;

    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 16, 22, 0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '任务',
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
                    pending.isEmpty ? '还没有任务' : '${pending.length} 个待办',
                    style: TextStyle(fontSize: 12, color: palette.textFaint),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 14, 22, 0),
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    height: 48,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      color: palette.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: palette.border, width: 1),
                    ),
                    child: Center(
                      child: TextField(
                        controller: _controller,
                        focusNode: _focus,
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => _submit(),
                        style: TextStyle(fontSize: 14, color: palette.text),
                        cursorColor: palette.accent,
                        decoration: InputDecoration(
                          isDense: true,
                          border: InputBorder.none,
                          hintText: '要专注做什么？',
                          hintStyle: TextStyle(
                            fontSize: 14,
                            color: palette.textFaint,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                GestureDetector(
                  onTap: _canSubmit ? _submit : null,
                  child: AnimatedContainer(
                    duration: AppMetrics.fast,
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: _canSubmit
                          ? palette.accent.withValues(alpha: 0.9)
                          : palette.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: _canSubmit
                            ? palette.accent
                            : palette.border,
                        width: 1,
                      ),
                    ),
                    child: Icon(
                      Icons.add_rounded,
                      size: 22,
                      color: _canSubmit
                          ? Colors.white
                          : palette.textFaint,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: pending.isEmpty && done.isEmpty
                ? _EmptyState(palette: palette)
                : ListView(
                    padding: const EdgeInsets.fromLTRB(22, 16, 22, 24),
                    children: [
                      for (final task in pending)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _TaskTile(
                            task: task,
                            palette: palette,
                            active: task.id == widget.timer.activeTaskId,
                            onTap: () {
                              widget.timer.setActiveTask(task.id);
                              widget.onToast('已设为当前专注');
                            },
                            onToggle: () =>
                                widget.tasks.toggleDone(task.id),
                            onRemove: () {
                              widget.tasks.remove(task.id);
                              if (widget.timer.activeTaskId == task.id) {
                                widget.timer.setActiveTask(null);
                              }
                            },
                          ),
                        ),
                      if (done.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Text(
                              '已完成',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: palette.textFaint,
                                letterSpacing: 1,
                              ),
                            ),
                            const Spacer(),
                            GestureDetector(
                              onTap: widget.tasks.clearCompleted,
                              child: Text(
                                '清空',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: palette.textFaint,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        for (final task in done)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: _TaskTile(
                              task: task,
                              palette: palette,
                              active: false,
                              onTap: () =>
                                  widget.tasks.toggleDone(task.id),
                              onToggle: () =>
                                  widget.tasks.toggleDone(task.id),
                              onRemove: () =>
                                  widget.tasks.remove(task.id),
                            ),
                          ),
                      ],
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class _TaskTile extends StatelessWidget {
  const _TaskTile({
    required this.task,
    required this.palette,
    required this.active,
    required this.onTap,
    required this.onToggle,
    required this.onRemove,
  });

  final Task task;
  final Palette palette;
  final bool active;
  final VoidCallback onTap;
  final VoidCallback onToggle;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final done = task.completed;

    return GlassCard(
      onTap: onTap,
      highlight: active,
      padding: const EdgeInsets.fromLTRB(14, 13, 12, 13),
      radius: AppMetrics.radiusMd,
      child: Row(
        children: [
          GestureDetector(
            onTap: onToggle,
            child: AnimatedContainer(
              duration: AppMetrics.fast,
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: done
                    ? palette.accent.withValues(alpha: 0.9)
                    : Colors.transparent,
                border: Border.all(
                  color: done ? palette.accent : palette.borderStrong,
                  width: 1.4,
                ),
              ),
              child: done
                  ? const Icon(Icons.check_rounded, size: 14, color: Colors.white)
                  : null,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  task.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                    color: done ? palette.textFaint : palette.text,
                    decoration: done ? TextDecoration.lineThrough : null,
                    decorationColor: palette.textFaint,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    for (var i = 0; i < task.estimate; i++)
                      Container(
                        width: 5,
                        height: 5,
                        margin: const EdgeInsets.only(right: 3),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: i < task.done
                              ? palette.accent
                              : palette.borderStrong,
                        ),
                      ),
                    const SizedBox(width: 6),
                    Text(
                      '${task.done}/${task.estimate}',
                      style: TextStyle(
                        fontSize: 11,
                        color: palette.textFaint,
                        fontFeatures: const [
                          // ignore: prefer_const_constructors
                          FontFeature.tabularFigures(),
                        ],
                      ),
                    ),
                    if (active) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: palette.accent.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '当前',
                          style: TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w600,
                            color: palette.accent,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: onRemove,
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: Icon(
                Icons.close_rounded,
                size: 16,
                color: palette.textFaint,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.palette});

  final Palette palette;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 74,
            height: 74,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: palette.surface,
              border: Border.all(color: palette.border, width: 1),
            ),
            child: Icon(
              Icons.checklist_rounded,
              size: 30,
              color: palette.textFaint,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            '还没有任务',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: palette.textDim,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '写下一个目标，把它变成番茄',
            style: TextStyle(fontSize: 12, color: palette.textFaint),
          ),
        ],
      ),
    );
  }
}
