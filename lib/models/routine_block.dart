import 'package:flutter/material.dart';

enum BlockCategory {
  morning('בוקר', Color(0xFFFFB547), Color(0xFFFFF8E8)),
  work('עבודה', Color(0xFF5B9BD5), Color(0xFFEBF4FF)),
  study('למידה', Color(0xFF7C6EF8), Color(0xFFEEEAFF)),
  exercise('אימון', Color(0xFF4CAF82), Color(0xFFE8F8F0)),
  hobby('תחביב', Color(0xFFE57CA5), Color(0xFFFCEEF5)),
  selfCare('טיפול עצמי', Color(0xFFE57CA5), Color(0xFFFCEEF5)),
  social('חברה / משפחה', Color(0xFFF08045), Color(0xFFFEF3EC)),
  admin('סידורים', Color(0xFF9E9E9E), Color(0xFFF5F5F5)),
  evening('ערב', Color(0xFF7C6EF8), Color(0xFFEEEAFF)),
  sleep('שינה', Color(0xFF5B6EF8), Color(0xFFEEEAFF)),
  freeTime('זמן חופשי', Color(0xFF4CAF82), Color(0xFFE8F8F0));

  const BlockCategory(this.label, this.color, this.bgColor);
  final String label;
  final Color color;
  final Color bgColor;
}

const _sentinel = Object();

class RoutineBlock {
  final String id;
  final String title;
  final String? notes;
  final BlockCategory category;
  final String startTime; // "07:00"
  final int durationMinutes;
  final String flexibility; // hard | medium | soft
  final String protectionLevel; // high | medium | low
  final int bufferBeforeMinutes;
  final int bufferAfterMinutes;

  const RoutineBlock({
    required this.id,
    required this.title,
    this.notes,
    required this.category,
    required this.startTime,
    this.durationMinutes = 60,
    this.flexibility = 'hard',
    this.protectionLevel = 'medium',
    this.bufferBeforeMinutes = 5,
    this.bufferAfterMinutes = 5,
  });

  String get endTime {
    final parts = startTime.split(':');
    final totalMinutes =
        int.parse(parts[0]) * 60 + int.parse(parts[1]) + durationMinutes;
    final h = totalMinutes ~/ 60;
    final m = totalMinutes % 60;
    return '${(h % 24).toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';
  }

  String get timeRange => '$startTime – $endTime';

  /// Survival score for the scheduling engine (0–15).
  int get survivalScore {
    int score = 0;
    switch (protectionLevel) {
      case 'high':   score += 9;
      case 'medium': score += 6;
      default:       score += 3;
    }
    switch (flexibility) {
      case 'hard':   score += 6;
      case 'medium': score += 4;
      default:       score += 2;
    }
    return score;
  }

  RoutineBlock copyWith({
    String? id,
    String? title,
    Object? notes = _sentinel,
    BlockCategory? category,
    String? startTime,
    int? durationMinutes,
    String? flexibility,
    String? protectionLevel,
    int? bufferBeforeMinutes,
    int? bufferAfterMinutes,
  }) =>
      RoutineBlock(
        id: id ?? this.id,
        title: title ?? this.title,
        notes: notes == _sentinel ? this.notes : notes as String?,
        category: category ?? this.category,
        startTime: startTime ?? this.startTime,
        durationMinutes: durationMinutes ?? this.durationMinutes,
        flexibility: flexibility ?? this.flexibility,
        protectionLevel: protectionLevel ?? this.protectionLevel,
        bufferBeforeMinutes: bufferBeforeMinutes ?? this.bufferBeforeMinutes,
        bufferAfterMinutes: bufferAfterMinutes ?? this.bufferAfterMinutes,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        if (notes != null) 'notes': notes,
        'category': category.name,
        'startTime': startTime,
        'durationMinutes': durationMinutes,
        'flexibility': flexibility,
        'protectionLevel': protectionLevel,
        'bufferBeforeMinutes': bufferBeforeMinutes,
        'bufferAfterMinutes': bufferAfterMinutes,
      };

  factory RoutineBlock.fromJson(Map<String, dynamic> j) => RoutineBlock(
        id: j['id'] as String,
        title: j['title'] as String,
        notes: j['notes'] as String?,
        category: BlockCategory.values.byName(j['category'] as String),
        startTime: j['startTime'] as String,
        durationMinutes: j['durationMinutes'] as int? ?? 60,
        flexibility: j['flexibility'] as String? ?? 'hard',
        protectionLevel: j['protectionLevel'] as String? ?? 'medium',
        bufferBeforeMinutes: j['bufferBeforeMinutes'] as int? ?? 5,
        bufferAfterMinutes: j['bufferAfterMinutes'] as int? ?? 5,
      );
}
