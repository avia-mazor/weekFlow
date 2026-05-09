import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/services/encouragement_service.dart';
import '../core/services/in_app_messages_service.dart';
import '../core/scheduling/scheduling_engine.dart';
import '../core/utils/date_helper.dart';
import '../models/inbox_item.dart';
import '../models/scheduled_item.dart';
import '../models/task.dart';
import 'habit_logs_provider.dart';
import 'habits_provider.dart';
import 'inbox_provider.dart';
import 'schedule_provider.dart';

class HomeSummary {
  final DateTime date;
  final double dayProgress;
  final double overloadScore;
  final String overloadLabel;
  final ScheduledItem? currentItem;
  final ScheduledItem? nextItem;
  final List<ScheduledItem> mustDoItems;
  final int completedMustDo;
  final int carryOverCount;
  final List<ScheduledItem> carryOverItems;
  final int unscheduledCount;
  final List<InboxItem> unscheduledItems;
  final List<ScheduledItem> compactTimeline;
  final List<String> reminderHints;
  final String? encouragement;

  const HomeSummary({
    required this.date,
    required this.dayProgress,
    required this.overloadScore,
    required this.overloadLabel,
    required this.currentItem,
    required this.nextItem,
    required this.mustDoItems,
    required this.completedMustDo,
    required this.carryOverCount,
    required this.carryOverItems,
    required this.unscheduledCount,
    required this.unscheduledItems,
    required this.compactTimeline,
    required this.reminderHints,
    required this.encouragement,
  });
}

final homeSummaryProvider = Provider.family<HomeSummary, DateTime>((ref, date) {
  final now = DateTime.now();
  final schedule = ref.watch(dayScheduleProvider(date));
  final habits = ref.watch(habitsProvider);
  ref.watch(habitLogsProvider);
  final waitingInbox = ref
      .watch(inboxProvider)
      .where((item) => item.status == InboxStatus.waiting)
      .toList();

  final activeItems = schedule
      .where((item) => item.status == ScheduledStatus.scheduled)
      .toList()
    ..sort((a, b) => a.startTime.compareTo(b.startTime));
  final completedItems = schedule
      .where((item) => item.status == ScheduledStatus.completed)
      .toList();

  final current = _currentItem(activeItems, now);
  final next = _nextItem(activeItems, now);

  final mustDoBase = schedule
      .where((item) =>
          item.status == ScheduledStatus.scheduled ||
          item.status == ScheduledStatus.completed)
      .toList();
  final mustDo = _mustDoItems(mustDoBase, date).take(3).toList();
  final completedMustDo =
      mustDo.where((item) => item.status == ScheduledStatus.completed).length;

  final logsNotifier = ref.read(habitLogsProvider.notifier);
  final todayHabits = habits.where((habit) => habit.isScheduledOn(date)).toList();
  final habitDone =
      todayHabits.where((habit) => logsNotifier.isCompleted(habit.id, date)).length;

  final totalUnits = activeItems.length + completedItems.length + todayHabits.length;
  final completedUnits = completedItems.length + habitDone;
  final dayProgress =
      totalUnits > 0 ? (completedUnits / totalUnits).clamp(0.0, 1.0) : 0.0;

  final overloadScore = SchedulingEngine.computeOverloadScore(schedule);
  final overloadLabel = _overloadLabel(overloadScore);

  final carryOver = activeItems
      .where((item) =>
          item.movedFromDate != null &&
          DateHelper.isYesterday(item.movedFromDate!))
      .toList();

  final unscheduled = waitingInbox.where((item) {
    if (item.targetDate == null) return true;
    return DateHelper.isSameDay(item.targetDate!, date) ||
        item.targetDate!.isBefore(date);
  }).toList();

  final reminders = InAppMessagesService.buildHints(
    now: now,
    nextItem: next,
    remainingMustDo: (mustDo.length - completedMustDo).clamp(0, mustDo.length),
    carryOverCount: carryOver.length,
    unscheduledCount: unscheduled.length,
  );

  final encouragement = EncouragementService.buildMessage(
    dayProgress: dayProgress,
    completedMustDo: completedMustDo,
    totalMustDo: mustDo.length,
    carryOverCount: carryOver.length,
    overloadScore: overloadScore,
  );

  return HomeSummary(
    date: date,
    dayProgress: dayProgress,
    overloadScore: overloadScore,
    overloadLabel: overloadLabel,
    currentItem: current,
    nextItem: next,
    mustDoItems: mustDo,
    completedMustDo: completedMustDo,
    carryOverCount: carryOver.length,
    carryOverItems: carryOver.take(3).toList(),
    unscheduledCount: unscheduled.length,
    unscheduledItems: unscheduled.take(3).toList(),
    compactTimeline: _compactTimeline(activeItems, now),
    reminderHints: reminders,
    encouragement: encouragement,
  );
});

String _overloadLabel(double overloadScore) {
  if (overloadScore >= 0.75) return 'עמוס';
  if (overloadScore >= 0.45) return 'בינוני';
  return 'קל';
}

ScheduledItem? _currentItem(List<ScheduledItem> items, DateTime now) {
  final nowMinutes = _minutesOfDay(now);
  for (final item in items) {
    final start = _toMinutes(item.startTime);
    final end = _normalizedEnd(start, _toMinutes(item.endTime));
    if (start <= nowMinutes && nowMinutes < end) {
      return item;
    }
  }
  return null;
}

ScheduledItem? _nextItem(List<ScheduledItem> items, DateTime now) {
  final nowMinutes = _minutesOfDay(now);
  for (final item in items) {
    if (_toMinutes(item.startTime) > nowMinutes) return item;
  }
  return null;
}

List<ScheduledItem> _mustDoItems(List<ScheduledItem> items, DateTime date) {
  final tasks = items
      .where((item) => item.sourceType == ScheduledSourceType.task)
      .toList();
  tasks.sort((a, b) {
    final aRank = _mustDoRank(a, date);
    final bRank = _mustDoRank(b, date);
    if (aRank != bRank) return bRank.compareTo(aRank);
    return a.startTime.compareTo(b.startTime);
  });
  return tasks;
}

int _mustDoRank(ScheduledItem item, DateTime date) {
  int rank = item.survivalScore;
  if (item.taskMustDoToday) rank += 100;

  final dueDate = item.taskDueDate;
  if (dueDate != null) {
    if (DateHelper.isSameDay(dueDate, date)) {
      rank += 50;
    } else if (dueDate.isBefore(date)) {
      rank += 60;
    }
  }

  switch (item.flexibility) {
    case TaskFlexibility.hard:
      rank += 25;
      break;
    case TaskFlexibility.medium:
      rank += 10;
      break;
    case TaskFlexibility.soft:
      rank += 0;
      break;
    case null:
      break;
  }

  rank += (item.taskPriority?.index ?? 0) * 8;
  return rank;
}

List<ScheduledItem> _compactTimeline(List<ScheduledItem> activeItems, DateTime now) {
  if (activeItems.isEmpty) return const [];
  final nowMinutes = _minutesOfDay(now);
  final upcoming = activeItems.where((item) {
    final start = _toMinutes(item.startTime);
    final end = _normalizedEnd(start, _toMinutes(item.endTime));
    return end > nowMinutes;
  }).toList();
  if (upcoming.isNotEmpty) return upcoming.take(5).toList();
  return activeItems.take(5).toList();
}

int _toMinutes(String value) {
  final parts = value.split(':');
  return int.parse(parts[0]) * 60 + int.parse(parts[1]);
}

int _normalizedEnd(int start, int end) {
  if (end > start) return end;
  return end + 1440;
}

int _minutesOfDay(DateTime dt) => dt.hour * 60 + dt.minute;
