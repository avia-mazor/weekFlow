import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/day_state.dart';
import 'storage_provider.dart';

class DayStateNotifier extends StateNotifier<Map<String, DayState>> {
  DayStateNotifier(this._prefs) : super({}) {
    _load();
  }

  final SharedPreferences _prefs;
  static const _key = 'day_states_v1';

  void _load() {
    final raw = _prefs.getString(_key);
    if (raw == null) return;
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      state = map.map((k, v) =>
          MapEntry(k, DayState.fromJson(v as Map<String, dynamic>)));
    } catch (_) {
      state = {};
    }
  }

  Future<void> _save() async {
    await _prefs.setString(
        _key, jsonEncode(state.map((k, v) => MapEntry(k, v.toJson()))));
  }

  static String _dk(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  DayState getOrCreate(DateTime date) {
    final k = _dk(date);
    return state[k] ?? DayState.fresh(date);
  }

  Future<void> setEnergy(DateTime date, EnergyLevel level) async {
    final k = _dk(date);
    final current = getOrCreate(date);
    state = {...state, k: current.copyWith(energyLevel: level)};
    await _save();
  }

  Future<void> setNotes(DateTime date, String notes) async {
    final k = _dk(date);
    final current = getOrCreate(date);
    state = {...state, k: current.copyWith(notes: notes)};
    await _save();
  }

  Future<void> updateOverloadScore(DateTime date, double score) async {
    final k = _dk(date);
    final current = getOrCreate(date);
    state = {...state, k: current.copyWith(overloadScore: score)};
    await _save();
  }

  Future<void> incrementDisruption(DateTime date) async {
    final k = _dk(date);
    final current = getOrCreate(date);
    state = {
      ...state,
      k: current.copyWith(disruptionCount: current.disruptionCount + 1)
    };
    await _save();
  }
}

final dayStateProvider =
    StateNotifierProvider<DayStateNotifier, Map<String, DayState>>((ref) {
  return DayStateNotifier(ref.watch(sharedPreferencesProvider));
});

/// Convenience provider for today's state.
final todayStateProvider = Provider<DayState>((ref) {
  ref.watch(dayStateProvider);
  return ref.read(dayStateProvider.notifier).getOrCreate(DateTime.now());
});
