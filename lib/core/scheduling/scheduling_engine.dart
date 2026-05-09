import '../../models/fixed_event.dart';
import '../../models/habit.dart';
import '../../models/routine_block.dart';
import '../../models/schedule_change.dart';
import '../../models/scheduled_item.dart';
import '../../models/task.dart';
import 'day_capacity.dart';

/// Pure scheduling engine — no state, no providers.
/// All methods are static and operate on plain data.
class SchedulingEngine {
  SchedulingEngine._();

  // Day parameters
  static const _dayStartHour = 6; // 06:00
  static const _dayEndHour = 23; // 23:00
  static const _slotStep = 15; // 15-min granularity
  static const _defaultHabitDuration = 20; // minutes

  // ── Build ────────────────────────────────────────────────────────────────

  /// Compose a full day schedule from all sources.
  /// Returns items sorted by startTime.
  static List<ScheduledItem> buildDaySchedule({
    required DateTime date,
    required List<RoutineBlock> routineBlocks,
    required List<Task> tasks,
    required List<FixedEvent> events,
    required List<Habit> habits,
  }) {
    final items = <ScheduledItem>[];

    // 1. Fixed events — always immovable, highest priority
    for (final e in events) {
      items.add(_fromFixedEvent(e));
    }

    // 2. Routine blocks — backbone of the day
    for (final b in routineBlocks) {
      items.add(_fromRoutineBlock(b, date));
    }

    // 3. Tasks — placed in free slots
    for (final t in tasks) {
      if (t.completed) continue;
      final start = _findFreeSlot(
        durationMinutes: t.estimatedMinutes,
        existingItems: items,
        preferStart: t.preferredTimeStart,
        preferEnd: t.preferredTimeEnd,
      );
      if (start != null) {
        items.add(_fromTask(t, date, start));
      }
    }

    for (final h in habits.where((habit) => habit.isScheduledOn(date))) {
      final duration = h.minimumViableDurationMinutes > 0
          ? h.minimumViableDurationMinutes
          : _defaultHabitDuration;
      final start = _findFreeSlot(
        durationMinutes: duration,
        existingItems: items,
        preferStart: h.idealTimeStart ?? _preferredStartForHabit(h.preferredTime),
        preferEnd: h.idealTimeEnd,
      );
      if (start != null) {
        items.add(_fromHabit(h, date, start, duration));
      }
    }

    items.sort((a, b) => a.startTime.compareTo(b.startTime));
    return items;
  }

  // ── Conflict detection ───────────────────────────────────────────────────

  static List<({ScheduledItem a, ScheduledItem b})> detectConflicts(
      List<ScheduledItem> items) {
    final result = <({ScheduledItem a, ScheduledItem b})>[];
    final active = items.where((i) => i.isActive).toList();
    for (int i = 0; i < active.length; i++) {
      for (int j = i + 1; j < active.length; j++) {
        if (active[i].overlaps(active[j])) {
          result.add((a: active[i], b: active[j]));
        }
      }
    }
    return result;
  }

  // ── Rebalance ────────────────────────────────────────────────────────────

  /// Resolve conflicts by keeping higher-score items and moving the rest.
  /// Attempts to re-slot moved items within the same day before deferring to tomorrow.
  static RebalanceResult rebalanceDay({
    required List<ScheduledItem> items,
    required DateTime date,
  }) {
    // Sort: locked first, then by survival score desc
    final sorted = List.of(items)
      ..sort((a, b) {
        if (a.isLocked != b.isLocked) return a.isLocked ? -1 : 1;
        return b.survivalScore.compareTo(a.survivalScore);
      });

    final kept = <ScheduledItem>[];
    final moved = <ScheduledItem>[];
    final explanations = <String>[];

    for (final item in sorted) {
      final hasConflict = kept.any((k) => k.isActive && k.overlaps(item));

      if (!hasConflict) {
        kept.add(item);
        continue;
      }

      // Try to re-slot this item within today
      final newStart = _findFreeSlot(
        durationMinutes: item.durationMinutes,
        existingItems: kept,
        preferStart: item.startTime,
      );

      if (newStart != null) {
        final newEnd = _minutesToTime(_toMinutes(newStart) + item.durationMinutes);
        kept.add(item.copyWith(startTime: newStart, endTime: newEnd));
        explanations.add('"${item.title}" הוזז מ-${item.startTime} ל-$newStart');
      } else {
        moved.add(item.copyWith(
          status: ScheduledStatus.moved,
          movedFromDate: date,
          movedFromTime: item.startTime,
          movedReason: 'אין מקום פנוי היום',
        ));
        explanations.add('"${item.title}" הועבר למחר — אין מקום היום');
      }
    }

    return RebalanceResult(
      keptItems: kept..sort((a, b) => a.startTime.compareTo(b.startTime)),
      movedItems: moved,
      explanations: explanations,
    );
  }

  // ── Save My Day ──────────────────────────────────────────────────────────

  /// Keep only essential items; move the rest to tomorrow.
  /// Always preserves: locked items, critical tasks, one anchor block (morning/evening).
  static RebalanceResult saveMyDay({
    required List<ScheduledItem> items,
    required DateTime date,
  }) {
    final kept = <ScheduledItem>[];
    final moved = <ScheduledItem>[];
    final explanations = <String>[];

    bool keptMorning = false;
    bool keptEvening = false;

    // Sort by priority — locked and high-score first
    final sorted = List.of(items)
      ..sort((a, b) {
        if (a.isLocked != b.isLocked) return a.isLocked ? -1 : 1;
        return b.survivalScore.compareTo(a.survivalScore);
      });

    for (final item in sorted) {
      if (item.isLocked) {
        kept.add(item);
        continue;
      }

      // Always keep critical tasks (score ≥ 12)
      if (item.survivalScore >= 12) {
        kept.add(item);
        continue;
      }

      // Keep one morning block
      if (!keptMorning && item.blockCategory == BlockCategory.morning) {
        kept.add(item);
        keptMorning = true;
        continue;
      }

      // Keep one evening block
      if (!keptEvening && item.blockCategory == BlockCategory.evening) {
        kept.add(item);
        keptEvening = true;
        continue;
      }

      // Keep important items (score ≥ 8) unless day is overloaded
      if (item.survivalScore >= 8 && kept.length < 6) {
        kept.add(item);
        continue;
      }

      // Everything else moves
      moved.add(item.copyWith(
        status: ScheduledStatus.moved,
        movedFromDate: date,
        movedFromTime: item.startTime,
        movedReason: 'Save My Day — נשמרו רק הדברים החשובים',
      ));
      explanations.add('"${item.title}" הועבר למחר');
    }

    explanations.insert(
        0, 'נשמרו ${kept.length} פריטים, הועברו ${moved.length} למחר');

    return RebalanceResult(
      keptItems: kept..sort((a, b) => a.startTime.compareTo(b.startTime)),
      movedItems: moved,
      explanations: explanations,
    );
  }

  // ── Protect Routine ──────────────────────────────────────────────────────

  /// Mark morning / evening / work / study anchor blocks as locked.
  static List<ScheduledItem> protectRoutine(List<ScheduledItem> items) {
    const anchors = {
      BlockCategory.morning,
      BlockCategory.evening,
      BlockCategory.work,
      BlockCategory.study,
      BlockCategory.sleep,
    };
    return items.map((item) {
      if (item.blockCategory != null && anchors.contains(item.blockCategory)) {
        return item.copyWith(isLocked: true);
      }
      return item;
    }).toList();
  }

  // ── Carry-over ───────────────────────────────────────────────────────────

  /// Insert moved items into tomorrow's schedule, respecting tomorrow's capacity.
  ///
  /// Rules:
  ///   1. Never insert more than [maxCarryOver] items (default 3).
  ///   2. Stop inserting once tomorrow's load exceeds [capacity.maxLoadRatio].
  ///   3. Items with a higher survival score are inserted first.
  static List<ScheduledItem> insertCarryOver({
    required List<ScheduledItem> movedItems,
    required List<ScheduledItem> tomorrowItems,
    required DateTime tomorrow,
    int maxCarryOver = 3,
    DayCapacity capacity = DayCapacity.standard,
  }) {
    final result = List.of(tomorrowItems);
    int inserted = 0;

    // Higher-score items get priority in the carry-over queue.
    final sorted = List.of(movedItems)
      ..sort((a, b) => b.survivalScore.compareTo(a.survivalScore));

    for (final item in sorted) {
      if (inserted >= maxCarryOver) break;

      // Don't add if tomorrow is already at / above its capacity ceiling.
      if (!capacity.canAccommodate(item.durationMinutes, result)) break;

      final start = _findFreeSlot(
        durationMinutes: item.durationMinutes,
        existingItems: result,
        preferStart: item.startTime,
      );
      if (start == null) continue;

      final end = _minutesToTime(_toMinutes(start) + item.durationMinutes);
      result.add(item.copyWith(
        date: tomorrow,
        startTime: start,
        endTime: end,
        status: ScheduledStatus.scheduled,
        movedFromDate: item.movedFromDate ?? item.date,
      ));
      inserted++;
    }

    result.sort((a, b) => a.startTime.compareTo(b.startTime));
    return result;
  }

  // ── Overload score ───────────────────────────────────────────────────────

  /// Returns 0.0–1.0 overload score for the day.
  static double computeOverloadScore(List<ScheduledItem> items) {
    final maxMinutes = (_dayEndHour - _dayStartHour) * 60;
    final planned = items
        .where((i) => i.isActive)
        .fold<int>(0, (sum, i) => sum + i.durationMinutes);
    return (planned / maxMinutes).clamp(0.0, 1.0);
  }

  // ── Factories ────────────────────────────────────────────────────────────

  static ScheduledItem _fromFixedEvent(FixedEvent e) => ScheduledItem(
        id: 'event_${e.id}',
        sourceType: ScheduledSourceType.fixedEvent,
        sourceId: e.id,
        date: e.date,
        startTime: e.startTime,
        endTime: e.endTime,
        isLocked: true,
        isAutoScheduled: false,
        survivalScore: 20, // events are always highest priority
        title: e.title,
      );

  static ScheduledItem _fromRoutineBlock(RoutineBlock b, DateTime date) =>
      ScheduledItem(
        id: 'block_${b.id}_${date.toIso8601String().substring(0, 10)}',
        sourceType: ScheduledSourceType.routineBlock,
        sourceId: b.id,
        date: date,
        startTime: b.startTime,
        endTime: b.endTime,
        isLocked: b.flexibility == 'hard',
        isAutoScheduled: true,
        survivalScore: b.survivalScore,
        title: b.title,
        blockCategory: b.category,
      );

  static ScheduledItem _fromTask(Task t, DateTime date, String startTime) {
    final endTime =
        _minutesToTime(_toMinutes(startTime) + t.estimatedMinutes);
    return ScheduledItem(
      id: 'task_${t.id}_${date.toIso8601String().substring(0, 10)}',
      sourceType: ScheduledSourceType.task,
      sourceId: t.id,
      date: date,
      startTime: startTime,
      endTime: endTime,
      isLocked: !t.canMove,
      isAutoScheduled: true,
      survivalScore: t.survivalScore,
      title: t.title,
      taskPriority: t.priority,
      flexibility: t.flexibility,
      taskDueDate: t.dueDate,
      taskMustDoToday: t.mustDoToday,
    );
  }

  static ScheduledItem _fromHabit(
    Habit h,
    DateTime date,
    String startTime,
    int durationMinutes,
  ) {
    final endTime = _minutesToTime(_toMinutes(startTime) + durationMinutes);
    return ScheduledItem(
      id: 'habit_${h.id}_${date.toIso8601String().substring(0, 10)}',
      sourceType: ScheduledSourceType.habit,
      sourceId: h.id,
      date: date,
      startTime: startTime,
      endTime: endTime,
      isLocked: false,
      isAutoScheduled: true,
      survivalScore: 7,
      title: h.title,
    );
  }

  // ── Slot finder ──────────────────────────────────────────────────────────

  static String? _findFreeSlot({
    required int durationMinutes,
    required List<ScheduledItem> existingItems,
    String? preferStart,
    String? preferEnd,
  }) {
    final maxWindowMinutes = (_dayEndHour - _dayStartHour) * 60;
    if (durationMinutes <= 0 || durationMinutes > maxWindowMinutes) return null;

    final startSearchRaw = preferStart != null
        ? _toMinutes(preferStart)
        : _dayStartHour * 60;
    final endSearchRaw = preferEnd != null
        ? _toMinutes(preferEnd) - durationMinutes
        : _dayEndHour * 60 - durationMinutes;
    final minStart = _dayStartHour * 60;
    final maxStart = _dayEndHour * 60 - durationMinutes;
    final startSearch = startSearchRaw.clamp(minStart, maxStart);
    final endSearch = endSearchRaw.clamp(minStart, maxStart);
    if (endSearch < startSearch) return null;

    for (int t = startSearch; t <= endSearch; t += _slotStep) {
      final slotEnd = t + durationMinutes;
      final occupied = existingItems.any((item) {
        if (!item.isActive) return false;
        final itemStart = _toMinutes(item.startTime);
        final itemEnd = _normalizedEnd(itemStart, _toMinutes(item.endTime));
        return _rangesOverlap(t, slotEnd, itemStart, itemEnd);
      });
      if (!occupied) return _minutesToTime(t);
    }
    return null;
  }

  // ── Helpers ──────────────────────────────────────────────────────────────

  static int _toMinutes(String t) {
    final p = t.split(':');
    return int.parse(p[0]) * 60 + int.parse(p[1]);
  }

  static String _preferredStartForHabit(PreferredTime preferredTime) {
    switch (preferredTime) {
      case PreferredTime.morning:
        return '07:00';
      case PreferredTime.afternoon:
        return '13:00';
      case PreferredTime.evening:
        return '19:00';
      case PreferredTime.any:
        return '08:00';
    }
  }

  static int _normalizedEnd(int start, int end) {
    if (end > start) return end;
    return end + 1440;
  }

  static bool _rangesOverlap(int aStart, int aEnd, int bStart, int bEnd) {
    return aStart < bEnd && bStart < aEnd;
  }

  static String _minutesToTime(int m) {
    final h = (m ~/ 60) % 24;
    final min = m % 60;
    return '${h.toString().padLeft(2, '0')}:${min.toString().padLeft(2, '0')}';
  }
}
