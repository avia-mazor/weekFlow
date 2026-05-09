import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../models/task.dart';
import 'storage_provider.dart';

class TasksNotifier extends StateNotifier<List<Task>> {
  TasksNotifier(this._prefs) : super([]) {
    _load();
  }

  final SharedPreferences _prefs;
  static const _key = 'tasks_v1';
  static const _uuid = Uuid();

  void _load() {
    final raw = _prefs.getString(_key);
    if (raw == null) return;
    try {
      final list = jsonDecode(raw) as List;
      state =
          list.map((e) => Task.fromJson(e as Map<String, dynamic>)).toList();
    } catch (_) {
      state = [];
    }
  }

  Future<void> _save() async {
    await _prefs.setString(
        _key, jsonEncode(state.map((t) => t.toJson()).toList()));
  }

  Future<void> add({
    required String title,
    DateTime? dueDate,
    int estimatedMinutes = 30,
    TaskPriority priority = TaskPriority.medium,
    TaskFlexibility flexibility = TaskFlexibility.soft,
    bool mustDoToday = false,
    bool canMove = true,
    bool canSplit = false,
    int minSplitMinutes = 15,
    String? preferredTimeStart,
    String? preferredTimeEnd,
    EnergyType energyType = EnergyType.admin,
    String? notes,
  }) async {
    final task = Task(
      id: _uuid.v4(),
      title: title,
      dueDate: dueDate ?? DateTime.now(),
      estimatedMinutes: estimatedMinutes,
      priority: priority,
      flexibility: flexibility,
      mustDoToday: mustDoToday,
      createdAt: DateTime.now(),
      canMove: canMove,
      canSplit: canSplit,
      minSplitMinutes: minSplitMinutes,
      preferredTimeStart: preferredTimeStart,
      preferredTimeEnd: preferredTimeEnd,
      energyType: energyType,
      notes: notes,
    );
    state = [...state, task];
    await _save();
  }

  Future<void> update(Task task) async {
    state = state.map((t) => t.id == task.id ? task : t).toList();
    await _save();
  }

  Future<void> complete(String id) async {
    state = state
        .map((t) => t.id == id ? t.copyWith(completed: true) : t)
        .toList();
    await _save();
  }

  Future<void> uncomplete(String id) async {
    state = state
        .map((t) => t.id == id ? t.copyWith(completed: false) : t)
        .toList();
    await _save();
  }

  Future<void> delete(String id) async {
    state = state.where((t) => t.id != id).toList();
    await _save();
  }

  static DateTime _dayOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  List<Task> forDate(DateTime date) {
    final d = _dayOnly(date);
    return state.where((t) {
      if (t.dueDate == null) return false;
      return _dayOnly(t.dueDate!) == d;
    }).toList()
      ..sort((a, b) {
        if (a.completed != b.completed) return a.completed ? 1 : -1;
        return b.priority.index.compareTo(a.priority.index);
      });
  }

  List<Task> overdueFor(DateTime date) {
    final d = _dayOnly(date);
    return state.where((t) {
      if (t.dueDate == null || t.completed) return false;
      return _dayOnly(t.dueDate!).isBefore(d);
    }).toList()
      ..sort((a, b) => b.priority.index.compareTo(a.priority.index));
  }
}

final tasksProvider =
    StateNotifierProvider<TasksNotifier, List<Task>>((ref) {
  return TasksNotifier(ref.watch(sharedPreferencesProvider));
});
