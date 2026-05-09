import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../core/utils/date_helper.dart';
import '../models/routine_block.dart';
import '../models/routine_template.dart';
import 'storage_provider.dart';

class TemplatesNotifier extends StateNotifier<List<RoutineTemplate>> {
  TemplatesNotifier(this._prefs) : super([]) {
    _load();
  }

  final SharedPreferences _prefs;
  static const _key = 'templates_v1';
  static const _dayIndexSchemaKey = 'templates_day_index_schema_v2';
  static const _defaultSwapSchemaKey = 'templates_default_sun_fri_swap_v3';
  static const _uuid = Uuid();

  void _load() {
    final raw = _prefs.getString(_key);
    if (raw == null) {
      _initDefaults();
      return;
    }
    try {
      final list = jsonDecode(raw) as List;
      state = list
          .map((e) => RoutineTemplate.fromJson(e as Map<String, dynamic>))
          .toList();
      _migrateDayIndexIfNeeded();
      _migrateDefaultSunFriSwapIfNeeded();
    } catch (_) {
      _initDefaults();
    }
  }

  void _migrateDayIndexIfNeeded() {
    if (_prefs.getBool(_dayIndexSchemaKey) == true) return;
    state = state
        .map((t) => t.copyWith(
              applicableDays: t.applicableDays
                  .map((d) => (d + 1) % 7)
                  .toSet()
                  .toList()
                ..sort(),
            ))
        .toList();
    _prefs.setBool(_dayIndexSchemaKey, true);
    _save();
  }

  void _initDefaults() {
    state = [
      RoutineTemplate(
        id: _uuid.v4(),
        title: 'ימי עבודה',
        applicableDays: [1, 2, 3, 4, 5], // שני-שישי (ראשון הוחלף עם שישי)
        isDefault: true,
        blocks: [
          RoutineBlock(
            id: _uuid.v4(),
            title: 'שגרת בוקר',
            category: BlockCategory.morning,
            startTime: '07:00',
            durationMinutes: 60,
          ),
          RoutineBlock(
            id: _uuid.v4(),
            title: 'עבודה',
            category: BlockCategory.work,
            startTime: '09:00',
            durationMinutes: 240,
          ),
          RoutineBlock(
            id: _uuid.v4(),
            title: 'הפסקה',
            category: BlockCategory.freeTime,
            startTime: '13:00',
            durationMinutes: 60,
            flexibility: 'medium',
          ),
          RoutineBlock(
            id: _uuid.v4(),
            title: 'עבודה',
            category: BlockCategory.work,
            startTime: '14:00',
            durationMinutes: 180,
          ),
          RoutineBlock(
            id: _uuid.v4(),
            title: 'אימון',
            category: BlockCategory.exercise,
            startTime: '18:00',
            durationMinutes: 60,
            flexibility: 'medium',
          ),
          RoutineBlock(
            id: _uuid.v4(),
            title: 'שגרת ערב',
            category: BlockCategory.evening,
            startTime: '21:00',
            durationMinutes: 60,
          ),
          RoutineBlock(
            id: _uuid.v4(),
            title: 'שינה',
            category: BlockCategory.sleep,
            startTime: '23:00',
            durationMinutes: 480,
          ),
        ],
      ),
      RoutineTemplate(
        id: _uuid.v4(),
        title: 'סוף שבוע',
        applicableDays: [0, 6], // ראשון-שבת (שישי הוחלף עם ראשון)
        isDefault: true,
        blocks: [
          RoutineBlock(
            id: _uuid.v4(),
            title: 'בוקר רגוע',
            category: BlockCategory.morning,
            startTime: '09:00',
            durationMinutes: 90,
          ),
          RoutineBlock(
            id: _uuid.v4(),
            title: 'זמן חופשי',
            category: BlockCategory.freeTime,
            startTime: '11:00',
            durationMinutes: 120,
          ),
          RoutineBlock(
            id: _uuid.v4(),
            title: 'סידורים',
            category: BlockCategory.admin,
            startTime: '14:00',
            durationMinutes: 120,
            flexibility: 'soft',
          ),
          RoutineBlock(
            id: _uuid.v4(),
            title: 'חברה / משפחה',
            category: BlockCategory.social,
            startTime: '17:00',
            durationMinutes: 120,
          ),
          RoutineBlock(
            id: _uuid.v4(),
            title: 'שגרת ערב',
            category: BlockCategory.evening,
            startTime: '21:00',
            durationMinutes: 60,
          ),
        ],
      ),
    ];
    _prefs.setBool(_dayIndexSchemaKey, true);
    _prefs.setBool(_defaultSwapSchemaKey, true);
    _save();
  }

  void _migrateDefaultSunFriSwapIfNeeded() {
    if (_prefs.getBool(_defaultSwapSchemaKey) == true) return;

    int swapSunFri(int d) {
      if (d == 0) return 5;
      if (d == 5) return 0;
      return d;
    }

    state = state
        .map((t) => t.isDefault
            ? t.copyWith(
                applicableDays: t.applicableDays
                    .map(swapSunFri)
                    .toSet()
                    .toList()
                  ..sort(),
              )
            : t)
        .toList();

    _prefs.setBool(_defaultSwapSchemaKey, true);
    _save();
  }

  Future<void> _save() async {
    await _prefs.setString(_key, jsonEncode(state.map((t) => t.toJson()).toList()));
  }

  Future<void> add(RoutineTemplate template) async {
    state = [...state, template];
    await _save();
  }

  Future<void> update(RoutineTemplate template) async {
    state = state.map((t) => t.id == template.id ? template : t).toList();
    await _save();
  }

  Future<void> delete(String id) async {
    state = state.where((t) => t.id != id).toList();
    await _save();
  }

  List<RoutineBlock> blocksForDay(DateTime date) {
    final day = DateHelper.toZeroBased(date.weekday); // 0=Sun ... 6=Sat
    final blocks = <RoutineBlock>[];

    // Daily template (single applicable day) overrides generic templates
    // so deletions/customization for that day are reflected immediately.
    final dailyTemplates = state
        .where((t) => t.applicableDays.length == 1 && t.applicableDays.first == day)
        .toList();

    final sourceTemplates = dailyTemplates.isNotEmpty
        ? dailyTemplates
        : state.where((t) => t.applicableDays.contains(day)).toList();

    for (final template in sourceTemplates) {
      blocks.addAll(template.blocks);
    }
    blocks.sort((a, b) => a.startTime.compareTo(b.startTime));
    return blocks;
  }
}

final templatesProvider =
    StateNotifierProvider<TemplatesNotifier, List<RoutineTemplate>>((ref) {
  return TemplatesNotifier(ref.watch(sharedPreferencesProvider));
});
