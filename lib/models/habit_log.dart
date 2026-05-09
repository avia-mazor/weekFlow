class HabitLog {
  final String id;
  final String habitId;
  final DateTime date;
  final bool completed;
  final DateTime loggedAt;

  const HabitLog({
    required this.id,
    required this.habitId,
    required this.date,
    required this.completed,
    required this.loggedAt,
  });

  HabitLog copyWith({
    String? id,
    String? habitId,
    DateTime? date,
    bool? completed,
    DateTime? loggedAt,
  }) =>
      HabitLog(
        id: id ?? this.id,
        habitId: habitId ?? this.habitId,
        date: date ?? this.date,
        completed: completed ?? this.completed,
        loggedAt: loggedAt ?? this.loggedAt,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'habitId': habitId,
        'date': date.toIso8601String(),
        'completed': completed,
        'loggedAt': loggedAt.toIso8601String(),
      };

  factory HabitLog.fromJson(Map<String, dynamic> json) => HabitLog(
        id: json['id'] as String,
        habitId: json['habitId'] as String,
        date: DateTime.parse(json['date'] as String),
        completed: json['completed'] as bool? ?? false,
        loggedAt: DateTime.parse(json['loggedAt'] as String),
      );
}
