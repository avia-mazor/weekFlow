import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../models/inbox_item.dart';
import '../models/task.dart';
import 'storage_provider.dart';

class InboxNotifier extends StateNotifier<List<InboxItem>> {
  InboxNotifier(this._prefs) : super([]) {
    _load();
  }

  final SharedPreferences _prefs;
  static const _key = 'inbox_v1';
  static const _uuid = Uuid();

  void _load() {
    final raw = _prefs.getString(_key);
    if (raw == null) return;
    try {
      final list = jsonDecode(raw) as List;
      state = list
          .map((e) => InboxItem.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      state = [];
    }
  }

  Future<void> _save() async {
    await _prefs.setString(
        _key, jsonEncode(state.map((i) => i.toJson()).toList()));
  }

  // ── Queries ───────────────────────────────────────────────────────────────

  /// Items still waiting to be scheduled (not dismissed or already placed).
  List<InboxItem> get waiting =>
      state.where((i) => i.status == InboxStatus.waiting).toList()
        ..sort((a, b) {
          // High-priority tasks first, then by age (oldest first)
          final pa = a.priority?.index ?? 1;
          final pb = b.priority?.index ?? 1;
          if (pa != pb) return pb.compareTo(pa);
          return a.addedAt.compareTo(b.addedAt);
        });

  int get waitingCount =>
      state.where((i) => i.status == InboxStatus.waiting).length;

  // ── Mutations ─────────────────────────────────────────────────────────────

  /// Add an item to the inbox (called by the scheduling engine when it can't
  /// find a free slot for a task / habit).
  Future<void> add({
    required String title,
    required String sourceItemId,
    required String sourceType,
    DateTime? targetDate,
    int estimatedMinutes = 30,
    TaskPriority? priority,
    required String reason,
  }) async {
    final item = InboxItem(
      id: _uuid.v4(),
      title: title,
      sourceItemId: sourceItemId,
      sourceType: sourceType,
      addedAt: DateTime.now(),
      targetDate: targetDate,
      estimatedMinutes: estimatedMinutes,
      priority: priority,
      reason: reason,
    );
    state = [...state, item];
    await _save();
  }

  /// Mark an inbox item as successfully scheduled on [date].
  Future<void> markScheduled(String id, DateTime date) async {
    state = state.map((item) {
      if (item.id != id) return item;
      return item.copyWith(status: InboxStatus.scheduled, scheduledDate: date);
    }).toList();
    await _save();
  }

  /// User consciously dismisses this item — won't resurface automatically.
  Future<void> dismiss(String id) async {
    state = state.map((item) {
      if (item.id != id) return item;
      return item.copyWith(status: InboxStatus.dismissed);
    }).toList();
    await _save();
  }

  /// Remove a specific inbox entry entirely (e.g. the source task was deleted).
  Future<void> removeBySourceId(String sourceItemId) async {
    state = state.where((i) => i.sourceItemId != sourceItemId).toList();
    await _save();
  }

  /// Remove all entries with source IDs starting with [sourcePrefix].
  Future<void> removeBySourcePrefix(String sourcePrefix) async {
    state = state
        .where((i) => !i.sourceItemId.startsWith(sourcePrefix))
        .toList();
    await _save();
  }

  /// Clear all dismissed + scheduled entries (housekeeping).
  Future<void> clearResolved() async {
    state = state.where((i) => i.status == InboxStatus.waiting).toList();
    await _save();
  }
}

final inboxProvider =
    StateNotifierProvider<InboxNotifier, List<InboxItem>>((ref) {
  return InboxNotifier(ref.watch(sharedPreferencesProvider));
});

/// Convenience: count of items still waiting in the inbox.
final inboxWaitingCountProvider = Provider<int>((ref) {
  return ref.watch(inboxProvider.notifier).waitingCount;
});
