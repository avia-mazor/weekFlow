class FixedEvent {
  final String id;
  final String title;
  final DateTime date;
  final String startTime; // "10:00"
  final String endTime; // "11:00"
  final String? location;
  final String? notes;
  final bool isImmutable; // never auto-moved

  const FixedEvent({
    required this.id,
    required this.title,
    required this.date,
    required this.startTime,
    required this.endTime,
    this.location,
    this.notes,
    this.isImmutable = true,
  });

  int get durationMinutes {
    final s = _toMin(startTime);
    final e = _toMin(endTime);
    return e - s;
  }

  static int _toMin(String t) {
    final p = t.split(':');
    return int.parse(p[0]) * 60 + int.parse(p[1]);
  }

  FixedEvent copyWith({
    String? id,
    String? title,
    DateTime? date,
    String? startTime,
    String? endTime,
    String? location,
    String? notes,
    bool? isImmutable,
  }) =>
      FixedEvent(
        id: id ?? this.id,
        title: title ?? this.title,
        date: date ?? this.date,
        startTime: startTime ?? this.startTime,
        endTime: endTime ?? this.endTime,
        location: location ?? this.location,
        notes: notes ?? this.notes,
        isImmutable: isImmutable ?? this.isImmutable,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'date': date.toIso8601String(),
        'startTime': startTime,
        'endTime': endTime,
        'location': location,
        'notes': notes,
        'isImmutable': isImmutable,
      };

  factory FixedEvent.fromJson(Map<String, dynamic> j) => FixedEvent(
        id: j['id'] as String,
        title: j['title'] as String,
        date: DateTime.parse(j['date'] as String),
        startTime: j['startTime'] as String,
        endTime: j['endTime'] as String,
        location: j['location'] as String?,
        notes: j['notes'] as String?,
        isImmutable: j['isImmutable'] as bool? ?? true,
      );
}
