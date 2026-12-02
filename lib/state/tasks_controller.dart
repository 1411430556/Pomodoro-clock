import 'package:flutter/foundation.dart';

import '../models/models.dart';
import '../services/storage_service.dart';
import '../utils/time_utils.dart';

/// 任务清单
class TasksController extends ChangeNotifier {
  TasksController({StorageService? storage})
    : _storage = storage ?? StorageService.instance {
    _load();
  }

  static const String _key = 'pomodoro.tasks.v1';

  final StorageService _storage;
  final List<Task> _tasks = [];

  List<Task> get tasks => List.unmodifiable(_tasks);

  List<Task> get pending =>
      _tasks.where((t) => !t.completed).toList(growable: false);

  List<Task> get done =>
      _tasks.where((t) => t.completed).toList(growable: false);

  /// 新增任务，返回新任务 id
  String add(String title, {int estimate = 4}) {
    final task = Task(
      id: uid(),
      title: title,
      estimate: estimate,
      done: 0,
      completed: false,
      createdAt: DateTime.now().millisecondsSinceEpoch,
    );
    _tasks.add(task);
    _persist();
    notifyListeners();
    return task.id;
  }

  void update(String id, {String? title, int? estimate}) {
    final index = _tasks.indexWhere((t) => t.id == id);
    if (index < 0) return;
    _tasks[index] = _tasks[index].copyWith(title: title, estimate: estimate);
    _persist();
    notifyListeners();
  }

  void remove(String id) {
    _tasks.removeWhere((t) => t.id == id);
    _persist();
    notifyListeners();
  }

  void toggleDone(String id) {
    final index = _tasks.indexWhere((t) => t.id == id);
    if (index < 0) return;
    _tasks[index] = _tasks[index].copyWith(
      completed: !_tasks[index].completed,
    );
    _persist();
    notifyListeners();
  }

  /// 完成一个番茄，累加计数
  void bump(String id) {
    final index = _tasks.indexWhere((t) => t.id == id);
    if (index < 0) return;
    final task = _tasks[index];
    if (task.completed) return;
    _tasks[index] = task.copyWith(done: task.done + 1);
    _persist();
    notifyListeners();
  }

  void clearCompleted() {
    _tasks.removeWhere((t) => t.completed);
    _persist();
    notifyListeners();
  }

  Task? findById(String? id) {
    if (id == null) return null;
    for (final task in _tasks) {
      if (task.id == id) return task;
    }
    return null;
  }

  void _load() {
    final stored = _storage.readJson(_key);
    final list = stored?['tasks'];
    if (list is! List) return;
    for (final item in list) {
      if (item is! Map<String, dynamic>) continue;
      _tasks.add(
        Task(
          id: item['id'] as String? ?? uid(),
          title: item['title'] as String? ?? '',
          estimate: (item['estimate'] as num?)?.toInt() ?? 4,
          done: (item['done'] as num?)?.toInt() ?? 0,
          completed: item['completed'] as bool? ?? false,
          createdAt: (item['createdAt'] as num?)?.toInt() ?? 0,
        ),
      );
    }
  }

  void _persist() {
    _storage.writeJson(_key, {
      'tasks': _tasks
          .map(
            (t) => {
              'id': t.id,
              'title': t.title,
              'estimate': t.estimate,
              'done': t.done,
              'completed': t.completed,
              'createdAt': t.createdAt,
            },
          )
          .toList(),
    });
  }
}
