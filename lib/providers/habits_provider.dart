import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../models/habit.dart';
import 'storage_provider.dart';

class HabitsNotifier extends StateNotifier<List<Habit>> {
  HabitsNotifier(this._prefs) : super([]) {
    _load();
  }

  final SharedPreferences _prefs;
  static const _key = 'habits_v1';
  static const _dayIndexSchemaKey = 'habits_day_index_schema_v2';
  static const _uuid = Uuid();

  void _load() {
    final raw = _prefs.getString(_key);
    if (raw == null) return;
    try {
      final list = jsonDecode(raw) as List;
      state =
          list.map((e) => Habit.fromJson(e as Map<String, dynamic>)).toList();
      _migrateDayIndexIfNeeded();
    } catch (_) {
      state = [];
    }
  }

  // Migrate from old indexing (0=Mon...6=Sun) to new indexing (0=Sun...6=Sat)
  void _migrateDayIndexIfNeeded() {
    if (_prefs.getBool(_dayIndexSchemaKey) == true) return;
    state = state
        .map((h) => h.copyWith(
              targetDays: h.targetDays
                  .map((d) => (d + 1) % 7)
                  .toSet()
                  .toList()
                ..sort(),
            ))
        .toList();
    _prefs.setBool(_dayIndexSchemaKey, true);
    _save();
  }

  Future<void> _save() async {
    await _prefs.setString(
        _key, jsonEncode(state.map((h) => h.toJson()).toList()));
  }

  Future<void> add({
    required String title,
    required HabitCategory category,
    required List<int> targetDays,
    PreferredTime preferredTime = PreferredTime.any,
    int minimumViableDurationMinutes = 30,
  }) async {
    final habit = Habit(
      id: _uuid.v4(),
      title: title,
      category: category,
      targetDays: targetDays,
      preferredTime: preferredTime,
      createdAt: DateTime.now(),
      minimumViableDurationMinutes: minimumViableDurationMinutes,
    );
    state = [...state, habit];
    await _save();
  }

  Future<void> update(Habit habit) async {
    state = state.map((h) => h.id == habit.id ? habit : h).toList();
    await _save();
  }

  Future<void> delete(String id) async {
    state = state.where((h) => h.id != id).toList();
    await _save();
  }

  Future<void> toggleActive(String id) async {
    state = state
        .map((h) => h.id == id ? h.copyWith(active: !h.active) : h)
        .toList();
    await _save();
  }

  List<Habit> forDay(DateTime date) =>
      state.where((h) => h.isScheduledOn(date)).toList();
}

final habitsProvider =
    StateNotifierProvider<HabitsNotifier, List<Habit>>((ref) {
  return HabitsNotifier(ref.watch(sharedPreferencesProvider));
});
