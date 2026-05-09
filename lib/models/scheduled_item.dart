import 'routine_block.dart';
import 'task.dart';

enum ScheduledStatus { scheduled, completed, skipped, moved, cancelled }

enum ScheduledSourceType { task, habit, routineBlock, fixedEvent }

class ScheduledItem {
  final String id;
  final ScheduledSourceType sourceType;
  final String sourceId;
  final DateTime date;
  final String startTime; // "09:00"
  final String endTime; // "10:00"
  final ScheduledStatus status;
  final DateTime? movedFromDate;
  final String? movedFromTime;
  final String? movedReason;
  final bool isAutoScheduled;
  final bool isLocked; // user has pinned this
  final int survivalScore; // higher = more protected during rebalance
  // Cached display data
  final String title;
  final BlockCategory? blockCategory;
  final TaskPriority? taskPriority;
  final TaskFlexibility? flexibility;
  final DateTime? taskDueDate;
  final bool taskMustDoToday;

  const ScheduledItem({
    required this.id,
    required this.sourceType,
    required this.sourceId,
    required this.date,
    required this.startTime,
    required this.endTime,
    this.status = ScheduledStatus.scheduled,
    this.movedFromDate,
    this.movedFromTime,
    this.movedReason,
    this.isAutoScheduled = true,
    this.isLocked = false,
    required this.survivalScore,
    required this.title,
    this.blockCategory,
    this.taskPriority,
    this.flexibility,
    this.taskDueDate,
    this.taskMustDoToday = false,
  });

  int get durationMinutes {
    final s = _toMinutes(startTime);
    final e = _toMinutes(endTime);
    return e > s ? e - s : (e + 1440 - s);
  }

  bool get isActive =>
      status == ScheduledStatus.scheduled ||
      status == ScheduledStatus.completed;

  bool overlaps(ScheduledItem other) {
    final aStart = _toMinutes(startTime);
    final bStart = _toMinutes(other.startTime);
    final aEnd = _normalizedEnd(aStart, _toMinutes(endTime));
    final bEnd = _normalizedEnd(bStart, _toMinutes(other.endTime));
    return aStart < bEnd && bStart < aEnd;
  }

  static int _toMinutes(String t) {
    final p = t.split(':');
    return int.parse(p[0]) * 60 + int.parse(p[1]);
  }

  static int _normalizedEnd(int start, int end) {
    if (end > start) return end;
    return end + 1440;
  }

  ScheduledItem copyWith({
    String? id,
    ScheduledSourceType? sourceType,
    String? sourceId,
    DateTime? date,
    String? startTime,
    String? endTime,
    ScheduledStatus? status,
    DateTime? movedFromDate,
    String? movedFromTime,
    String? movedReason,
    bool? isAutoScheduled,
    bool? isLocked,
    int? survivalScore,
    String? title,
    BlockCategory? blockCategory,
    TaskPriority? taskPriority,
    TaskFlexibility? flexibility,
    DateTime? taskDueDate,
    bool? taskMustDoToday,
  }) =>
      ScheduledItem(
        id: id ?? this.id,
        sourceType: sourceType ?? this.sourceType,
        sourceId: sourceId ?? this.sourceId,
        date: date ?? this.date,
        startTime: startTime ?? this.startTime,
        endTime: endTime ?? this.endTime,
        status: status ?? this.status,
        movedFromDate: movedFromDate ?? this.movedFromDate,
        movedFromTime: movedFromTime ?? this.movedFromTime,
        movedReason: movedReason ?? this.movedReason,
        isAutoScheduled: isAutoScheduled ?? this.isAutoScheduled,
        isLocked: isLocked ?? this.isLocked,
        survivalScore: survivalScore ?? this.survivalScore,
        title: title ?? this.title,
        blockCategory: blockCategory ?? this.blockCategory,
        taskPriority: taskPriority ?? this.taskPriority,
        flexibility: flexibility ?? this.flexibility,
        taskDueDate: taskDueDate ?? this.taskDueDate,
        taskMustDoToday: taskMustDoToday ?? this.taskMustDoToday,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'sourceType': sourceType.name,
        'sourceId': sourceId,
        'date': date.toIso8601String(),
        'startTime': startTime,
        'endTime': endTime,
        'status': status.name,
        'movedFromDate': movedFromDate?.toIso8601String(),
        'movedFromTime': movedFromTime,
        'movedReason': movedReason,
        'isAutoScheduled': isAutoScheduled,
        'isLocked': isLocked,
        'survivalScore': survivalScore,
        'title': title,
        'blockCategory': blockCategory?.name,
        'taskPriority': taskPriority?.name,
        'flexibility': flexibility?.name,
        'taskDueDate': taskDueDate?.toIso8601String(),
        'taskMustDoToday': taskMustDoToday,
      };

  factory ScheduledItem.fromJson(Map<String, dynamic> j) => ScheduledItem(
        id: j['id'] as String,
        sourceType:
            ScheduledSourceType.values.byName(j['sourceType'] as String),
        sourceId: j['sourceId'] as String,
        date: DateTime.parse(j['date'] as String),
        startTime: j['startTime'] as String,
        endTime: j['endTime'] as String,
        status: ScheduledStatus.values.byName(j['status'] as String),
        movedFromDate: j['movedFromDate'] != null
            ? DateTime.parse(j['movedFromDate'] as String)
            : null,
        movedFromTime: j['movedFromTime'] as String?,
        movedReason: j['movedReason'] as String?,
        isAutoScheduled: j['isAutoScheduled'] as bool? ?? true,
        isLocked: j['isLocked'] as bool? ?? false,
        survivalScore: j['survivalScore'] as int? ?? 5,
        title: j['title'] as String,
        blockCategory: j['blockCategory'] != null
            ? BlockCategory.values.byName(j['blockCategory'] as String)
            : null,
        taskPriority: j['taskPriority'] != null
            ? TaskPriority.values.byName(j['taskPriority'] as String)
            : null,
        flexibility: j['flexibility'] != null
            ? TaskFlexibility.values.byName(j['flexibility'] as String)
            : null,
        taskDueDate: j['taskDueDate'] != null
            ? DateTime.parse(j['taskDueDate'] as String)
            : null,
        taskMustDoToday: j['taskMustDoToday'] as bool? ?? false,
      );
}
