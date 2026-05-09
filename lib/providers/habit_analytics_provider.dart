import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/habit.dart';
import '../models/routine_block.dart';
import '../models/scheduled_item.dart';
import 'schedule_provider.dart';

class HabitCategoryInsight {
  final HabitCategory category;
  final int plannedCount;
  final int completedCount;
  final int missedCount;
  final int plannedMinutes;
  final int completedMinutes;
  final int missedMinutes;
  final double completionRate;
  final double trendDelta;

  const HabitCategoryInsight({
    required this.category,
    required this.plannedCount,
    required this.completedCount,
    required this.missedCount,
    required this.plannedMinutes,
    required this.completedMinutes,
    required this.missedMinutes,
    required this.completionRate,
    required this.trendDelta,
  });
}

class HabitsAnalyticsSummary {
  final List<HabitCategoryInsight> categoryInsights;
  final double overallCompletionRate;
  final double overallTrendDelta;
  final int freeTimeMinutesToday;
  final int completedTaskMinutesToday;

  const HabitsAnalyticsSummary({
    required this.categoryInsights,
    required this.overallCompletionRate,
    required this.overallTrendDelta,
    required this.freeTimeMinutesToday,
    required this.completedTaskMinutesToday,
  });
}

final habitsAnalyticsProvider = Provider<HabitsAnalyticsSummary>((ref) {
  final now = DateTime.now();
  final notifier = ref.read(scheduleProvider.notifier);
  ref.watch(scheduleProvider);

  final currentDays = List.generate(
    14,
    (i) => DateTime(now.year, now.month, now.day).subtract(Duration(days: 13 - i)),
  );
  final previousDays = List.generate(
    14,
    (i) => DateTime(now.year, now.month, now.day).subtract(Duration(days: 27 - i)),
  );

  final currentItems = <ScheduledItem>[];
  for (final d in currentDays) {
    notifier.ensureScheduleBuilt(d);
    currentItems.addAll(notifier.peekSchedule(d));
  }

  final previousItems = <ScheduledItem>[];
  for (final d in previousDays) {
    notifier.ensureScheduleBuilt(d);
    previousItems.addAll(notifier.peekSchedule(d));
  }

  final currentAgg = _aggregateByCategory(currentItems);
  final previousAgg = _aggregateByCategory(previousItems);

  final insights = HabitCategory.values.map((category) {
    final nowS = currentAgg[category] ?? const _Accum();
    final prevS = previousAgg[category] ?? const _Accum();

    final nowRate = nowS.plannedCount > 0
        ? nowS.completedCount / nowS.plannedCount
        : 0.0;
    final prevRate = prevS.plannedCount > 0
        ? prevS.completedCount / prevS.plannedCount
        : 0.0;

    return HabitCategoryInsight(
      category: category,
      plannedCount: nowS.plannedCount,
      completedCount: nowS.completedCount,
      missedCount: (nowS.plannedCount - nowS.completedCount).clamp(0, nowS.plannedCount),
      plannedMinutes: nowS.plannedMinutes,
      completedMinutes: nowS.completedMinutes,
      missedMinutes: (nowS.plannedMinutes - nowS.completedMinutes)
          .clamp(0, nowS.plannedMinutes),
      completionRate: nowRate,
      trendDelta: nowRate - prevRate,
    );
  }).toList();

  final totalPlanned = insights.fold<int>(0, (s, i) => s + i.plannedCount);
  final totalDone = insights.fold<int>(0, (s, i) => s + i.completedCount);
  final overallNowRate = totalPlanned > 0 ? totalDone / totalPlanned : 0.0;

  final prevPlanned = previousAgg.values.fold<int>(0, (s, i) => s + i.plannedCount);
  final prevDone = previousAgg.values.fold<int>(0, (s, i) => s + i.completedCount);
  final overallPrevRate = prevPlanned > 0 ? prevDone / prevPlanned : 0.0;

  final todayItems = notifier.peekSchedule(DateTime(now.year, now.month, now.day));
  final completedTaskMinutes = _completedTaskMinutesInWindow(
    todayItems,
    windowStartMinute: 9 * 60,
    windowEndMinute: 24 * 60,
  );

  const windowMinutes = 15 * 60;
  final freeMinutes = (windowMinutes - completedTaskMinutes).clamp(0, windowMinutes);

  return HabitsAnalyticsSummary(
    categoryInsights: insights,
    overallCompletionRate: overallNowRate,
    overallTrendDelta: overallNowRate - overallPrevRate,
    freeTimeMinutesToday: freeMinutes,
    completedTaskMinutesToday: completedTaskMinutes,
  );
});

Map<HabitCategory, _Accum> _aggregateByCategory(List<ScheduledItem> items) {
  final map = <HabitCategory, _Accum>{
    for (final c in HabitCategory.values) c: const _Accum(),
  };

  for (final item in items) {
    final category = _mapItemCategory(item);
    if (category == null) continue;
    final status = item.status;
    final countsAsPlanned = status == ScheduledStatus.scheduled ||
        status == ScheduledStatus.completed ||
        status == ScheduledStatus.moved ||
        status == ScheduledStatus.skipped;
    if (!countsAsPlanned) continue;

    final prev = map[category] ?? const _Accum();
    final done = status == ScheduledStatus.completed;
    map[category] = _Accum(
      plannedCount: prev.plannedCount + 1,
      completedCount: prev.completedCount + (done ? 1 : 0),
      plannedMinutes: prev.plannedMinutes + item.durationMinutes,
      completedMinutes: prev.completedMinutes + (done ? item.durationMinutes : 0),
    );
  }

  return map;
}

HabitCategory? _mapItemCategory(ScheduledItem item) {
  if (item.blockCategory != null) {
    switch (item.blockCategory!) {
      case BlockCategory.exercise:
        return HabitCategory.sport;
      case BlockCategory.work:
      case BlockCategory.study:
      case BlockCategory.admin:
        return HabitCategory.work;
      case BlockCategory.selfCare:
      case BlockCategory.sleep:
        return HabitCategory.health;
      case BlockCategory.social:
      case BlockCategory.evening:
      case BlockCategory.freeTime:
      case BlockCategory.hobby:
        return HabitCategory.hobby;
      case BlockCategory.morning:
        return HabitCategory.personal;
    }
  }

  switch (item.sourceType) {
    case ScheduledSourceType.habit:
      return HabitCategory.health;
    case ScheduledSourceType.task:
      return HabitCategory.work;
    case ScheduledSourceType.fixedEvent:
      return HabitCategory.personal;
    case ScheduledSourceType.routineBlock:
      return HabitCategory.personal;
  }
}

class _Accum {
  final int plannedCount;
  final int completedCount;
  final int plannedMinutes;
  final int completedMinutes;

  const _Accum({
    this.plannedCount = 0,
    this.completedCount = 0,
    this.plannedMinutes = 0,
    this.completedMinutes = 0,
  });
}

int _completedTaskMinutesInWindow(
  List<ScheduledItem> items, {
  required int windowStartMinute,
  required int windowEndMinute,
}) {
  var total = 0;
  for (final item in items) {
    if (item.sourceType != ScheduledSourceType.task) continue;
    if (item.status != ScheduledStatus.completed) continue;
    final start = _toMinutes(item.startTime);
    final end = _normalizeEnd(start, _toMinutes(item.endTime));
    total += _overlapMinutes(start, end, windowStartMinute, windowEndMinute);
  }
  return total;
}

int _toMinutes(String hhmm) {
  final parts = hhmm.split(':');
  return int.parse(parts[0]) * 60 + int.parse(parts[1]);
}

int _normalizeEnd(int start, int end) => end > start ? end : end + 1440;

int _overlapMinutes(int aStart, int aEnd, int bStart, int bEnd) {
  final s = aStart > bStart ? aStart : bStart;
  final e = aEnd < bEnd ? aEnd : bEnd;
  final overlap = e - s;
  return overlap > 0 ? overlap : 0;
}
