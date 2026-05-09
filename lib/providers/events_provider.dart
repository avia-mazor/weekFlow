import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../models/fixed_event.dart';
import 'storage_provider.dart';

class EventsNotifier extends StateNotifier<List<FixedEvent>> {
  EventsNotifier(this._prefs) : super([]) {
    _load();
  }

  final SharedPreferences _prefs;
  static const _key = 'fixed_events_v1';
  static const _uuid = Uuid();

  void _load() {
    final raw = _prefs.getString(_key);
    if (raw == null) return;
    try {
      final list = jsonDecode(raw) as List;
      state =
          list.map((e) => FixedEvent.fromJson(e as Map<String, dynamic>)).toList();
    } catch (_) {
      state = [];
    }
  }

  Future<void> _save() async {
    await _prefs.setString(
        _key, jsonEncode(state.map((e) => e.toJson()).toList()));
  }

  Future<void> add({
    required String title,
    required DateTime date,
    required String startTime,
    required String endTime,
    String? location,
    String? notes,
  }) async {
    final event = FixedEvent(
      id: _uuid.v4(),
      title: title,
      date: date,
      startTime: startTime,
      endTime: endTime,
      location: location,
      notes: notes,
    );
    state = [...state, event];
    await _save();
  }

  Future<void> update(FixedEvent event) async {
    state = state.map((e) => e.id == event.id ? event : e).toList();
    await _save();
  }

  Future<void> delete(String id) async {
    state = state.where((e) => e.id != id).toList();
    await _save();
  }

  static DateTime _dayOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  List<FixedEvent> forDate(DateTime date) {
    final d = _dayOnly(date);
    return state
        .where((e) => _dayOnly(e.date) == d)
        .toList()
      ..sort((a, b) => a.startTime.compareTo(b.startTime));
  }
}

final eventsProvider =
    StateNotifierProvider<EventsNotifier, List<FixedEvent>>((ref) {
  return EventsNotifier(ref.watch(sharedPreferencesProvider));
});
