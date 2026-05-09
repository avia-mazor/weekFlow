import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../core/scheduling/scheduling_engine.dart';
import '../core/scheduling/day_capacity.dart';
import '../models/habit.dart';
import '../models/inbox_item.dart';
import '../models/schedule_change.dart';
import '../models/scheduled_item.dart';
import '../models/task.dart';
import 'events_provider.dart';
import 'habits_provider.dart';
import 'inbox_provider.dart';
import 'storage_provider.dart';
import 'tasks_provider.dart';
import 'templates_provider.dart';

/// Manages the actual daily schedules — the live, modifiable layer on top
/// of templates, tasks, events, and habits.
class ScheduleNotifier extends StateNotifier<Map<String, List<ScheduledItem>>> {
  ScheduleNotifier(this._prefs, this._ref) : super({}) {
    _load();
  }

  final SharedPreferences _prefs;
  final Ref _ref;
  static const _storageKey = 'schedules_v1';
  static const _changesKey = 'schedule_changes_v1';
  static const _uuid = Uuid();

  // ── Persistence ──────────────────────────────────────────────────────────

  void _load() {
    final raw = _prefs.getString(_storageKey);
    if (raw == null) return;
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      state = map.map((k, v) => MapEntry(
            k,
            (v as List)
                .map((e) => ScheduledItem.fromJson(e as Map<String, dynamic>))
                .toList(),
          ));
    } catch (_) {
      state = {};
    }
  }

  Future<void> _save() async {
    await _prefs.setString(
      _storageKey,
      jsonEncode(state.map((k, v) =>
          MapEntry(k, v.map((i) => i.toJson()).toList()))),
    );
  }

  // ── Day key helper ───────────────────────────────────────────────────────

  static String _key(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  static String dayKey(DateTime date) => _key(date);

  // ── Build / get schedule ─────────────────────────────────────────────────

  /// Returns the schedule for the given date.
  /// Builds from sources if not yet generated.
  List<ScheduledItem> getSchedule(DateTime date) {
    final k = _key(date);
    if (state.containsKey(k)) return state[k]!;
    return _buildAndStore(date);
  }

  /// Non-mutating read for provider builds.
  List<ScheduledItem> peekSchedule(DateTime date) {
    final k = _key(date);
    return state[k] ?? const <ScheduledItem>[];
  }

  /// Safe lazy build trigger that avoids mutating state during provider build.
  void ensureScheduleBuilt(DateTime date) {
    final k = _key(date);
    if (state.containsKey(k)) return;
    Future<void>.delayed(Duration.zero, () {
      if (!state.containsKey(k)) {
        _buildAndStore(date);
      }
    });
  }

  List<ScheduledItem> _buildAndStore(DateTime date) {
    final blocks = _ref.read(templatesProvider.notifier).blocksForDay(date);
    final tasks = _ref.read(tasksProvider.notifier).forDate(date);
    final overdue = _ref.read(tasksProvider.notifier).overdueFor(date);
    final events = _ref.read(eventsProvider.notifier).forDate(date);
    final habits = _ref.read(habitsProvider.notifier).forDay(date);
    final taskCandidates = [...tasks, ...overdue];

    final items = SchedulingEngine.buildDaySchedule(
      date: date,
      routineBlocks: blocks,
      tasks: taskCandidates,
      events: events,
      habits: habits,
    );

    _syncInboxForUnscheduled(
      date: date,
      taskCandidates: taskCandidates,
      habits: habits,
      scheduledItems: items,
    );

    final k = _key(date);
    state = {...state, k: items};
    _save();
    return items;
  }

  void _syncInboxForUnscheduled({
    required DateTime date,
    required List<Task> taskCandidates,
    required List<Habit> habits,
    required List<ScheduledItem> scheduledItems,
  }) {
    final inboxNotifier = _ref.read(inboxProvider.notifier);
    final waitingSourceIds = _ref
        .read(inboxProvider)
        .where((i) => i.status == InboxStatus.waiting)
        .map((i) => i.sourceItemId)
        .toSet();

    final scheduledTaskIds = scheduledItems
        .where((i) => i.sourceType == ScheduledSourceType.task)
        .map((i) => i.sourceId)
        .toSet();
    final scheduledHabitIds = scheduledItems
        .where((i) => i.sourceType == ScheduledSourceType.habit)
        .map((i) => i.sourceId)
        .toSet();

    for (final task in taskCandidates) {
      if (scheduledTaskIds.contains(task.id)) {
        inboxNotifier.removeBySourceId(task.id);
        continue;
      }
      if (!waitingSourceIds.contains(task.id)) {
        inboxNotifier.add(
          title: task.title,
          sourceItemId: task.id,
          sourceType: 'task',
          targetDate: date,
          estimatedMinutes: task.estimatedMinutes,
          priority: task.priority,
          reason: 'לא נמצא חלון פנוי ביום הזה',
        );
      }
    }

    for (final habit in habits) {
      final habitSourceKey = '${habit.id}_${_key(date)}';
      if (scheduledHabitIds.contains(habit.id)) {
        inboxNotifier.removeBySourceId(habitSourceKey);
        continue;
      }
      if (!waitingSourceIds.contains(habitSourceKey)) {
        inboxNotifier.add(
          title: habit.title,
          sourceItemId: habitSourceKey,
          sourceType: 'habit',
          targetDate: date,
          estimatedMinutes: habit.minimumViableDurationMinutes > 0
              ? habit.minimumViableDurationMinutes
              : 20,
          reason: 'ההרגל לא שובץ בגלל עומס',
        );
      }
    }
  }

  /// Force-rebuild the schedule for a date (e.g., after template changes).
  void rebuild(DateTime date) {
    final k = _key(date);
    final newState = Map.of(state)..remove(k);
    state = newState;
    _buildAndStore(date);
  }

  /// Clears one cached date so next read rebuilds from current sources.
  void invalidateDate(DateTime date) {
    final k = _key(date);
    if (!state.containsKey(k)) return;
    final newState = Map.of(state)..remove(k);
    state = newState;
    _save();
  }

  /// Clears all cached schedules (used after broad source changes).
  void invalidateAll() {
    if (state.isEmpty) return;
    state = {};
    _save();
  }

  // ── Item mutations ───────────────────────────────────────────────────────

  Future<void> completeItem(String itemId, DateTime date) async {
    _updateItem(date, itemId,
        (i) => i.copyWith(status: ScheduledStatus.completed));
  }

  Future<void> skipItem(String itemId, DateTime date) async {
    _updateItem(
        date, itemId, (i) => i.copyWith(status: ScheduledStatus.skipped));
  }

  Future<void> lockItem(String itemId, DateTime date) async {
    _updateItem(date, itemId, (i) => i.copyWith(isLocked: !i.isLocked));
  }

  Future<void> moveItemToTomorrow(String itemId, DateTime date) async {
    final tomorrow = date.add(const Duration(days: 1));
    final k = _key(date);
    final items = List<ScheduledItem>.from(
      state[k] ?? const <ScheduledItem>[],
    );
    final idx = items.indexWhere((i) => i.id == itemId);
    if (idx < 0) return;

    final item = items[idx];
    items[idx] = item.copyWith(
      status: ScheduledStatus.moved,
      movedFromDate: date,
      movedFromTime: item.startTime,
      movedReason: 'הועבר ידנית למחר',
    );

    // Insert into tomorrow
    final tomorrowItems = List.of(getSchedule(tomorrow));
    final newItems = SchedulingEngine.insertCarryOver(
      movedItems: [item],
      tomorrowItems: tomorrowItems,
      tomorrow: tomorrow,
    );

    state = {
      ...state,
      k: items,
      _key(tomorrow): newItems,
    };
    await _save();

    _recordChange(ScheduleChange(
      id: _uuid.v4(),
      itemId: itemId,
      itemTitle: item.title,
      fromDate: date,
      fromTime: item.startTime,
      toDate: tomorrow,
      reason: 'הועבר ידנית למחר',
      trigger: ChangeTrigger.userAction,
      wasUserApproved: true,
      createdAt: DateTime.now(),
    ));
  }

  RebalanceResult moveItemToTime({
    required String itemId,
    required DateTime date,
    required String newStartTime,
  }) {
    final k = _key(date);
    final items = List<ScheduledItem>.from(getSchedule(date));
    final idx = items.indexWhere((i) => i.id == itemId);
    if (idx < 0) {
      return RebalanceResult(
        keptItems: items,
        movedItems: const [],
        explanations: const ['הפריט לא נמצא בלו"ז.'],
      );
    }

    final current = items[idx];
    if (current.isLocked || current.sourceType == ScheduledSourceType.fixedEvent) {
      return RebalanceResult(
        keptItems: items,
        movedItems: const [],
        explanations: const ['אי אפשר להזיז פריט נעול או אירוע קשיח.'],
      );
    }

    final newStart = _normalizeQuarterHour(newStartTime);
    final newEnd = _minutesToTime(_toMinutes(newStart) + current.durationMinutes);

    items[idx] = current.copyWith(
      startTime: newStart,
      endTime: newEnd,
      status: ScheduledStatus.scheduled,
      movedReason: 'הוזז ידנית בלוח המלא',
    );

    final result = SchedulingEngine.rebalanceDay(items: items, date: date);
    final tomorrow = date.add(const Duration(days: 1));
    final tomorrowItems = List<ScheduledItem>.from(getSchedule(tomorrow));
    final newTomorrow = SchedulingEngine.insertCarryOver(
      movedItems: result.movedItems,
      tomorrowItems: tomorrowItems,
      tomorrow: tomorrow,
    );

    state = {
      ...state,
      k: result.keptItems,
      _key(tomorrow): newTomorrow,
    };
    _save();

    _recordChange(ScheduleChange(
      id: _uuid.v4(),
      itemId: current.id,
      itemTitle: current.title,
      fromDate: date,
      fromTime: current.startTime,
      toDate: date,
      toTime: newStart,
      reason: 'הוזז ידנית במסך לוח מלא',
      trigger: ChangeTrigger.userAction,
      wasUserApproved: true,
      createdAt: DateTime.now(),
    ));

    return RebalanceResult(
      keptItems: result.keptItems,
      movedItems: result.movedItems,
      explanations: [
        '"${current.title}" הוזז ל-$newStart',
        ...result.explanations,
      ],
    );
  }

  Future<RebalanceResult> addOneTimeEventAndRebalance({
    required DateTime date,
    required String title,
    required String startTime,
    required int durationMinutes,
    String? notes,
  }) async {
    final normalizedStart = _normalizeQuarterHour(startTime);
    final endTime =
        _minutesToTime(_toMinutes(normalizedStart) + durationMinutes);

    await _ref.read(eventsProvider.notifier).add(
          title: title,
          date: date,
          startTime: normalizedStart,
          endTime: endTime,
          notes: notes,
        );

    rebuild(date);
    final result = rebalanceDay(date);
    return RebalanceResult(
      keptItems: result.keptItems,
      movedItems: result.movedItems,
      explanations: [
        'נוסף אירוע חד-פעמי: "$title" ($normalizedStart-$endTime)',
        ...result.explanations,
      ],
    );
  }

  // ── Smart actions ────────────────────────────────────────────────────────

  RebalanceResult rebalanceDay(DateTime date) {
    final items = getSchedule(date);
    final result = SchedulingEngine.rebalanceDay(items: items, date: date);

    final k = _key(date);
    final tomorrow = date.add(const Duration(days: 1));
    final tomorrowItems = List.of(getSchedule(tomorrow));

    final newTomorrow = SchedulingEngine.insertCarryOver(
      movedItems: result.movedItems,
      tomorrowItems: tomorrowItems,
      tomorrow: tomorrow,
    );

    state = {
      ...state,
      k: result.keptItems,
      _key(tomorrow): newTomorrow,
    };
    _save();
    return result;
  }

  RebalanceResult saveMyDay(DateTime date) {
    final items = getSchedule(date);
    final result = SchedulingEngine.saveMyDay(items: items, date: date);

    final k = _key(date);
    final tomorrow = date.add(const Duration(days: 1));
    final tomorrowItems = List.of(getSchedule(tomorrow));

    final newTomorrow = SchedulingEngine.insertCarryOver(
      movedItems: result.movedItems,
      tomorrowItems: tomorrowItems,
      tomorrow: tomorrow,
      maxCarryOver: 2,
      capacity: DayCapacity.light,
    );

    state = {
      ...state,
      k: result.keptItems,
      _key(tomorrow): newTomorrow,
    };
    _save();
    return result;
  }

  void protectRoutine(DateTime date) {
    final k = _key(date);
    final items = getSchedule(date);
    final protected = SchedulingEngine.protectRoutine(items);
    state = {...state, k: protected};
    _save();
  }

  double overloadScore(DateTime date) {
    return SchedulingEngine.computeOverloadScore(getSchedule(date));
  }

  // ── Change history ───────────────────────────────────────────────────────

  List<ScheduleChange> get changeHistory {
    final raw = _prefs.getString(_changesKey);
    if (raw == null) return [];
    try {
      final list = jsonDecode(raw) as List;
      return list
          .map((e) => ScheduleChange.fromJson(e as Map<String, dynamic>))
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    } catch (_) {
      return [];
    }
  }

  Future<void> _recordChange(ScheduleChange change) async {
    final history = changeHistory;
    history.insert(0, change);
    final trimmed = history.take(100).toList(); // keep last 100 changes
    await _prefs.setString(
        _changesKey, jsonEncode(trimmed.map((c) => c.toJson()).toList()));
  }

  // ── Internal helpers ─────────────────────────────────────────────────────

  void _updateItem(
      DateTime date, String itemId, ScheduledItem Function(ScheduledItem) fn) {
    final k = _key(date);
    final items = List.of(state[k] ?? getSchedule(date));
    final idx = items.indexWhere((i) => i.id == itemId);
    if (idx < 0) return;
    items[idx] = fn(items[idx]);
    state = {...state, k: items};
    _save();
  }

  static int _toMinutes(String t) {
    final p = t.split(':');
    return int.parse(p[0]) * 60 + int.parse(p[1]);
  }

  static String _minutesToTime(int m) {
    final safe = ((m % 1440) + 1440) % 1440;
    final h = safe ~/ 60;
    final min = safe % 60;
    return '${h.toString().padLeft(2, '0')}:${min.toString().padLeft(2, '0')}';
  }

  static String _normalizeQuarterHour(String t) {
    final minutes = _toMinutes(t);
    final rounded = ((minutes / 15).round() * 15).clamp(0, 23 * 60 + 45);
    return _minutesToTime(rounded);
  }
}

final scheduleProvider =
    StateNotifierProvider<ScheduleNotifier, Map<String, List<ScheduledItem>>>(
        (ref) {
  return ScheduleNotifier(ref.watch(sharedPreferencesProvider), ref);
});

/// Convenience provider for a specific date's schedule.
final dayScheduleProvider =
    Provider.family<List<ScheduledItem>, DateTime>((ref, date) {
  final schedules = ref.watch(scheduleProvider); // rebuild when schedule changes
  final notifier = ref.read(scheduleProvider.notifier);
  notifier.ensureScheduleBuilt(date);
  return schedules[ScheduleNotifier.dayKey(date)] ?? const <ScheduledItem>[];
});
