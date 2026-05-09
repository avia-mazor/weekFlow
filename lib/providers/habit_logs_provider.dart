import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../models/habit.dart';
import '../models/habit_log.dart';
import 'storage_provider.dart';

class HabitLogsNotifier extends StateNotifier<List<HabitLog>> {
  HabitLogsNotifier(this._prefs) : super([]) {
    _load();
  }

  final SharedPreferences _prefs;
  static const _key = 'habit_logs_v1';
  static const _uuid = Uuid();

  void _load() {
    final raw = _prefs.getString(_key);
    if (raw == null) return;
    try {
      final list = jsonDecode(raw) as List;
      state = list
          .map((e) => HabitLog.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      state = [];
    }
  }

  Future<void> _save() async {
    await _prefs.setString(
        _key, jsonEncode(state.map((l) => l.toJson()).toList()));
  }

  static DateTime _dayOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  bool isCompleted(String habitId, DateTime date) {
    final d = _dayOnly(date);
    return state.any((log) =>
        log.habitId == habitId &&
        _dayOnly(log.date) == d &&
        log.completed);
  }

  Future<void> toggle(String habitId, DateTime date) async {
    final d = _dayOnly(date);
    final idx = state.indexWhere(
        (log) => log.habitId == habitId && _dayOnly(log.date) == d);

    if (idx >= 0) {
      final updated = state[idx].copyWith(
        completed: !state[idx].completed,
        loggedAt: DateTime.now(),
      );
      state = [
        ...state.sublist(0, idx),
        updated,
        ...state.sublist(idx + 1),
      ];
    } else {
      state = [
        ...state,
        HabitLog(
          id: _uuid.v4(),
          habitId: habitId,
          date: d,
          completed: true,
          loggedAt: DateTime.now(),
        ),
      ];
    }
    await _save();
  }

  /// Consecutive days with the habit completed (up to today).
  int getStreak(String habitId, List<Habit> habits) {
    final habit = habits.firstWhere(
      (h) => h.id == habitId,
      orElse: () => throw StateError('Habit $habitId not found'),
    );
    int streak = 0;
    DateTime day = _dayOnly(DateTime.now());

    for (int i = 0; i < 365; i++) {
      if (habit.isScheduledOn(day)) {
        if (isCompleted(habitId, day)) {
          streak++;
        } else {
          // Allow today to still be pending
          if (i == 0) {
            day = day.subtract(const Duration(days: 1));
            continue;
          }
          break;
        }
      }
      day = day.subtract(const Duration(days: 1));
    }
    return streak;
  }

  /// 0.0 – 1.0 completion for the week starting at weekStart.
  double weeklyCompletion(List<Habit> habits, DateTime weekStart) {
    int total = 0;
    int done = 0;
    for (int i = 0; i < 7; i++) {
      final day = weekStart.add(Duration(days: i));
      for (final habit in habits) {
        if (habit.isScheduledOn(day)) {
          total++;
          if (isCompleted(habit.id, day)) done++;
        }
      }
    }
    return total > 0 ? done / total : 0.0;
  }

  /// 0.0 – 1.0 completion for today only.
  double todayCompletion(List<Habit> habits) {
    final today = DateTime.now();
    final todayHabits = habits.where((h) => h.isScheduledOn(today)).toList();
    if (todayHabits.isEmpty) return 0.0;
    final done = todayHabits.where((h) => isCompleted(h.id, today)).length;
    return done / todayHabits.length;
  }
}

final habitLogsProvider =
    StateNotifierProvider<HabitLogsNotifier, List<HabitLog>>((ref) {
  return HabitLogsNotifier(ref.watch(sharedPreferencesProvider));
});
