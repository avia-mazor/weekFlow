import 'task.dart';

/// Status of an item sitting in the unscheduled inbox.
enum InboxStatus {
  /// Waiting to be scheduled — engine hasn't found a slot yet.
  waiting,

  /// Successfully scheduled on [scheduledDate].
  scheduled,

  /// User explicitly dismissed this item (won't resurface automatically).
  dismissed,
}

/// Represents an item that the scheduling engine could not place on any day.
///
/// This is a queue of "things that have fallen off the schedule" — they need
/// user attention. The inbox is separate from tasks/habits so the main schedule
/// remains clean while nothing is silently lost.
class InboxItem {
  /// Unique ID for this inbox entry.
  final String id;

  /// Display title (copied from the source model at the time of creation).
  final String title;

  /// The ID of the source [Task], [Habit], or [RoutineBlock] that couldn't fit.
  final String sourceItemId;

  /// Type of source, used for routing the user to the right editor.
  final String sourceType; // 'task' | 'habit' | 'routineBlock'

  /// When this item entered the inbox.
  final DateTime addedAt;

  /// The date the item was originally intended for.
  final DateTime? targetDate;

  /// Estimated duration in minutes (carried over from the source model).
  final int estimatedMinutes;

  /// Priority (carried over from the source model; null for non-task items).
  final TaskPriority? priority;

  /// Current status of this inbox entry.
  final InboxStatus status;

  /// Human-readable explanation of why the item couldn't be scheduled.
  final String reason;

  /// If [status] == [InboxStatus.scheduled], the date it was scheduled on.
  final DateTime? scheduledDate;

  const InboxItem({
    required this.id,
    required this.title,
    required this.sourceItemId,
    required this.sourceType,
    required this.addedAt,
    this.targetDate,
    this.estimatedMinutes = 30,
    this.priority,
    this.status = InboxStatus.waiting,
    required this.reason,
    this.scheduledDate,
  });

  InboxItem copyWith({
    String? id,
    String? title,
    String? sourceItemId,
    String? sourceType,
    DateTime? addedAt,
    DateTime? targetDate,
    int? estimatedMinutes,
    TaskPriority? priority,
    InboxStatus? status,
    String? reason,
    DateTime? scheduledDate,
  }) =>
      InboxItem(
        id: id ?? this.id,
        title: title ?? this.title,
        sourceItemId: sourceItemId ?? this.sourceItemId,
        sourceType: sourceType ?? this.sourceType,
        addedAt: addedAt ?? this.addedAt,
        targetDate: targetDate ?? this.targetDate,
        estimatedMinutes: estimatedMinutes ?? this.estimatedMinutes,
        priority: priority ?? this.priority,
        status: status ?? this.status,
        reason: reason ?? this.reason,
        scheduledDate: scheduledDate ?? this.scheduledDate,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'sourceItemId': sourceItemId,
        'sourceType': sourceType,
        'addedAt': addedAt.toIso8601String(),
        'targetDate': targetDate?.toIso8601String(),
        'estimatedMinutes': estimatedMinutes,
        'priority': priority?.name,
        'status': status.name,
        'reason': reason,
        'scheduledDate': scheduledDate?.toIso8601String(),
      };

  factory InboxItem.fromJson(Map<String, dynamic> j) => InboxItem(
        id: j['id'] as String,
        title: j['title'] as String,
        sourceItemId: j['sourceItemId'] as String,
        sourceType: j['sourceType'] as String,
        addedAt: DateTime.parse(j['addedAt'] as String),
        targetDate: j['targetDate'] != null
            ? DateTime.parse(j['targetDate'] as String)
            : null,
        estimatedMinutes: j['estimatedMinutes'] as int? ?? 30,
        priority: j['priority'] != null
            ? TaskPriority.values.byName(j['priority'] as String)
            : null,
        status: InboxStatus.values.byName(j['status'] as String? ?? 'waiting'),
        reason: j['reason'] as String? ?? '',
        scheduledDate: j['scheduledDate'] != null
            ? DateTime.parse(j['scheduledDate'] as String)
            : null,
      );
}
