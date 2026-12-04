/// 任务
class Task {
  Task({
    required this.id,
    required this.title,
    required this.estimate,
    required this.done,
    required this.completed,
    required this.createdAt,
  });

  final String id;
  final String title;
  final int estimate;
  final int done;
  final bool completed;
  final int createdAt;

  Task copyWith({String? title, int? estimate, int? done, bool? completed}) {
    return Task(
      id: id,
      title: title ?? this.title,
      estimate: estimate ?? this.estimate,
      done: done ?? this.done,
      completed: completed ?? this.completed,
      createdAt: createdAt,
    );
  }
}
