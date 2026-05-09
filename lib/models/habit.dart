import 'package:flutter/material.dart';

import '../core/utils/date_helper.dart';

enum HabitCategory {
  health('בריאות', Color(0xFF4CAF82), Color(0xFFE8F8F0)),
  sport('ספורט', Color(0xFF00A86B), Color(0xFFE5F8EF)),
  work('עבודה', Color(0xFF5B9BD5), Color(0xFFEBF4FF)),
  hobby('תחביבים', Color(0xFFFF8A65), Color(0xFFFFF1EB)),
  personal('אישי', Color(0xFF7C6EF8), Color(0xFFEEEAFF)),
  selfCare('טיפול עצמי', Color(0xFFE57CA5), Color(0xFFFCEEF5)),
  learning('למידה', Color(0xFFFFB547), Color(0xFFFFF8E8));

  const HabitCategory(this.label, this.color, this.bgColor);
  final String label;
  final Color color;
  final Color bgColor;
}

enum PreferredTime {
  morning('בוקר'),
  afternoon('צהריים'),
  evening('ערב'),
  any('כל שעה');

  const PreferredTime(this.label);
  final String label;
}

class Habit {
  final String id;
  final String title;
  final HabitCategory category;
  final List<int> targetDays; // 0=Sun … 6=Sat
  final PreferredTime preferredTime;
  final bool active;
  final DateTime createdAt;
  final int minimumViableDurationMinutes;
  final String? idealTimeStart;
  final String? idealTimeEnd;
  final bool canBeEmbeddedInBlock;

  const Habit({
    required this.id,
    required this.title,
    required this.category,
    required this.targetDays,
    this.preferredTime = PreferredTime.any,
    this.active = true,
    required this.createdAt,
    this.minimumViableDurationMinutes = 0,
    this.idealTimeStart,
    this.idealTimeEnd,
    this.canBeEmbeddedInBlock = false,
  });

  bool isScheduledOn(DateTime date) {
    final day = DateHelper.toZeroBased(date.weekday);
    return active && targetDays.contains(day);
  }

  Habit copyWith({
    String? id,
    String? title,
    HabitCategory? category,
    List<int>? targetDays,
    PreferredTime? preferredTime,
    bool? active,
    DateTime? createdAt,
    int? minimumViableDurationMinutes,
    String? idealTimeStart,
    String? idealTimeEnd,
    bool? canBeEmbeddedInBlock,
  }) =>
      Habit(
        id: id ?? this.id,
        title: title ?? this.title,
        category: category ?? this.category,
        targetDays: targetDays ?? this.targetDays,
        preferredTime: preferredTime ?? this.preferredTime,
        active: active ?? this.active,
        createdAt: createdAt ?? this.createdAt,
        minimumViableDurationMinutes:
            minimumViableDurationMinutes ?? this.minimumViableDurationMinutes,
        idealTimeStart: idealTimeStart ?? this.idealTimeStart,
        idealTimeEnd: idealTimeEnd ?? this.idealTimeEnd,
        canBeEmbeddedInBlock: canBeEmbeddedInBlock ?? this.canBeEmbeddedInBlock,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'category': category.name,
        'targetDays': targetDays,
        'preferredTime': preferredTime.name,
        'active': active,
        'createdAt': createdAt.toIso8601String(),
        'minimumViableDurationMinutes': minimumViableDurationMinutes,
        'idealTimeStart': idealTimeStart,
        'idealTimeEnd': idealTimeEnd,
        'canBeEmbeddedInBlock': canBeEmbeddedInBlock,
      };

  factory Habit.fromJson(Map<String, dynamic> j) => Habit(
        id: j['id'] as String,
        title: j['title'] as String,
        category: HabitCategory.values.byName(j['category'] as String),
        targetDays: List<int>.from(j['targetDays'] as List),
        preferredTime: PreferredTime.values.byName(j['preferredTime'] as String),
        active: j['active'] as bool? ?? true,
        createdAt: DateTime.parse(j['createdAt'] as String),
        minimumViableDurationMinutes:
            j['minimumViableDurationMinutes'] as int? ?? 0,
        idealTimeStart: j['idealTimeStart'] as String?,
        idealTimeEnd: j['idealTimeEnd'] as String?,
        canBeEmbeddedInBlock: j['canBeEmbeddedInBlock'] as bool? ?? false,
      );
}
