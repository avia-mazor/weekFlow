enum TaskPriority {
  low('נמוך'),
  medium('בינוני'),
  high('גבוה');

  const TaskPriority(this.label);
  final String label;
}

enum TaskFlexibility {
  hard('קבוע'),
  medium('גמיש'),
  soft('נדחה בקלות');

  const TaskFlexibility(this.label);
  final String label;
}

enum EnergyType {
  deep('עבודה עמוקה'),
  light('קל'),
  social('חברתי'),
  admin('אדמין'),
  creative('יצירתי');

  const EnergyType(this.label);
  final String label;
}

class Task {
  final String id;
  final String title;
  final DateTime? dueDate;
  final int estimatedMinutes;
  final TaskPriority priority;
  final TaskFlexibility flexibility;
  final bool mustDoToday;
  final bool completed;
  final DateTime createdAt;
  // Scheduling intelligence
  final bool canMove;
  final bool canSplit;
  final int minSplitMinutes;
  final String? preferredTimeStart; // "14:00" — null = anytime
  final String? preferredTimeEnd;   // "18:00" — null = anytime
  final EnergyType energyType;
  final String? notes;

  const Task({
    required this.id,
    required this.title,
    this.dueDate,
    this.estimatedMinutes = 30,
    this.priority = TaskPriority.medium,
    this.flexibility = TaskFlexibility.soft,
    this.mustDoToday = false,
    this.completed = false,
    required this.createdAt,
    this.canMove = true,
    this.canSplit = false,
    this.minSplitMinutes = 15,
    this.preferredTimeStart,
    this.preferredTimeEnd,
    this.energyType = EnergyType.admin,
    this.notes,
  });

  bool get isOverdue {
    if (dueDate == null || completed) return false;
    final today = DateTime.now();
    final todayOnly = DateTime(today.year, today.month, today.day);
    final dueOnly = DateTime(dueDate!.year, dueDate!.month, dueDate!.day);
    return dueOnly.isBefore(todayOnly);
  }

  /// Survival score used by the scheduling engine (0–18).
  int get survivalScore {
    int score = (priority.index + 1) * 3; // 3 / 6 / 9
    switch (flexibility) {
      case TaskFlexibility.hard:   score += 4;
      case TaskFlexibility.medium: score += 2;
      case TaskFlexibility.soft:   break;
    }
    if (mustDoToday) score += 3;
    if (isOverdue)   score += 2;
    return score;
  }

  Task copyWith({
    String? id,
    String? title,
    DateTime? dueDate,
    int? estimatedMinutes,
    TaskPriority? priority,
    TaskFlexibility? flexibility,
    bool? mustDoToday,
    bool? completed,
    DateTime? createdAt,
    bool? canMove,
    bool? canSplit,
    int? minSplitMinutes,
    String? preferredTimeStart,
    String? preferredTimeEnd,
    EnergyType? energyType,
    String? notes,
  }) =>
      Task(
        id: id ?? this.id,
        title: title ?? this.title,
        dueDate: dueDate ?? this.dueDate,
        estimatedMinutes: estimatedMinutes ?? this.estimatedMinutes,
        priority: priority ?? this.priority,
        flexibility: flexibility ?? this.flexibility,
        mustDoToday: mustDoToday ?? this.mustDoToday,
        completed: completed ?? this.completed,
        createdAt: createdAt ?? this.createdAt,
        canMove: canMove ?? this.canMove,
        canSplit: canSplit ?? this.canSplit,
        minSplitMinutes: minSplitMinutes ?? this.minSplitMinutes,
        preferredTimeStart: preferredTimeStart ?? this.preferredTimeStart,
        preferredTimeEnd: preferredTimeEnd ?? this.preferredTimeEnd,
        energyType: energyType ?? this.energyType,
        notes: notes ?? this.notes,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'dueDate': dueDate?.toIso8601String(),
        'estimatedMinutes': estimatedMinutes,
        'priority': priority.name,
        'flexibility': flexibility.name,
        'mustDoToday': mustDoToday,
        'completed': completed,
        'createdAt': createdAt.toIso8601String(),
        'canMove': canMove,
        'canSplit': canSplit,
        'minSplitMinutes': minSplitMinutes,
        'preferredTimeStart': preferredTimeStart,
        'preferredTimeEnd': preferredTimeEnd,
        'energyType': energyType.name,
        'notes': notes,
      };

  factory Task.fromJson(Map<String, dynamic> j) => Task(
        id: j['id'] as String,
        title: j['title'] as String,
        dueDate: j['dueDate'] != null ? DateTime.parse(j['dueDate'] as String) : null,
        estimatedMinutes: j['estimatedMinutes'] as int? ?? 30,
        priority: TaskPriority.values.byName(j['priority'] as String? ?? 'medium'),
        flexibility: TaskFlexibility.values.byName(j['flexibility'] as String? ?? 'soft'),
        mustDoToday: j['mustDoToday'] as bool? ?? false,
        completed: j['completed'] as bool? ?? false,
        createdAt: DateTime.parse(j['createdAt'] as String),
        canMove: j['canMove'] as bool? ?? true,
        canSplit: j['canSplit'] as bool? ?? false,
        minSplitMinutes: j['minSplitMinutes'] as int? ?? 15,
        preferredTimeStart: j['preferredTimeStart'] as String?,
        preferredTimeEnd: j['preferredTimeEnd'] as String?,
        energyType: EnergyType.values.byName(j['energyType'] as String? ?? 'admin'),
        notes: j['notes'] as String?,
      );
}
