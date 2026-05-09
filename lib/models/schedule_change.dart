import 'scheduled_item.dart';

enum ChangeTrigger { userAction, autoRebalance, saveMyDay, protectRoutine, carryOver }

class ScheduleChange {
  final String id;
  final String itemId;
  final String itemTitle;
  final DateTime fromDate;
  final String? fromTime;
  final DateTime toDate;
  final String? toTime;
  final String reason;
  final ChangeTrigger trigger;
  final bool wasUserApproved;
  final DateTime createdAt;

  const ScheduleChange({
    required this.id,
    required this.itemId,
    required this.itemTitle,
    required this.fromDate,
    this.fromTime,
    required this.toDate,
    this.toTime,
    required this.reason,
    required this.trigger,
    this.wasUserApproved = false,
    required this.createdAt,
  });

  String get summary {
    final from = fromTime != null ? 'ב-$fromTime' : '';
    final to = toTime != null ? 'ל-$toTime' : '';
    return '"$itemTitle" הוזז $from $to';
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'itemId': itemId,
        'itemTitle': itemTitle,
        'fromDate': fromDate.toIso8601String(),
        'fromTime': fromTime,
        'toDate': toDate.toIso8601String(),
        'toTime': toTime,
        'reason': reason,
        'trigger': trigger.name,
        'wasUserApproved': wasUserApproved,
        'createdAt': createdAt.toIso8601String(),
      };

  factory ScheduleChange.fromJson(Map<String, dynamic> j) => ScheduleChange(
        id: j['id'] as String,
        itemId: j['itemId'] as String,
        itemTitle: j['itemTitle'] as String,
        fromDate: DateTime.parse(j['fromDate'] as String),
        fromTime: j['fromTime'] as String?,
        toDate: DateTime.parse(j['toDate'] as String),
        toTime: j['toTime'] as String?,
        reason: j['reason'] as String,
        trigger: ChangeTrigger.values.byName(j['trigger'] as String),
        wasUserApproved: j['wasUserApproved'] as bool? ?? false,
        createdAt: DateTime.parse(j['createdAt'] as String),
      );
}

class RebalanceResult {
  final List<ScheduledItem> keptItems;
  final List<ScheduledItem> movedItems;
  final List<String> explanations;

  const RebalanceResult({
    required this.keptItems,
    required this.movedItems,
    this.explanations = const [],
  });

  bool get hasChanges => movedItems.isNotEmpty;

  String get summary {
    if (!hasChanges) return 'כל הפריטים נשמרו ביום';
    return '${keptItems.length} נשמרו, ${movedItems.length} הועברו';
  }
}

// Avoid circular import — forward declare ScheduledItem reference
// (actual import is in scheduling_engine.dart)
// This file is safe to import from anywhere.
