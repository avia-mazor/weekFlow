enum EnergyLevel { low, medium, high }

class DayState {
  final DateTime date;
  final EnergyLevel energyLevel;
  final int capacityMinutes; // realistic planned minutes
  final int bufferMinutes; // reserved as buffer
  final int disruptionCount; // times day was disrupted
  final int carryOverCount; // items brought from previous day
  final double overloadScore; // 0.0–1.0
  final String? notes;

  const DayState({
    required this.date,
    this.energyLevel = EnergyLevel.medium,
    this.capacityMinutes = 600, // 10 hours
    this.bufferMinutes = 60,
    this.disruptionCount = 0,
    this.carryOverCount = 0,
    this.overloadScore = 0.0,
    this.notes,
  });

  bool get isOverloaded => overloadScore > 0.75;
  bool get hasCarryOver => carryOverCount > 0;

  DayState copyWith({
    DateTime? date,
    EnergyLevel? energyLevel,
    int? capacityMinutes,
    int? bufferMinutes,
    int? disruptionCount,
    int? carryOverCount,
    double? overloadScore,
    String? notes,
  }) =>
      DayState(
        date: date ?? this.date,
        energyLevel: energyLevel ?? this.energyLevel,
        capacityMinutes: capacityMinutes ?? this.capacityMinutes,
        bufferMinutes: bufferMinutes ?? this.bufferMinutes,
        disruptionCount: disruptionCount ?? this.disruptionCount,
        carryOverCount: carryOverCount ?? this.carryOverCount,
        overloadScore: overloadScore ?? this.overloadScore,
        notes: notes ?? this.notes,
      );

  Map<String, dynamic> toJson() => {
        'date': date.toIso8601String(),
        'energyLevel': energyLevel.name,
        'capacityMinutes': capacityMinutes,
        'bufferMinutes': bufferMinutes,
        'disruptionCount': disruptionCount,
        'carryOverCount': carryOverCount,
        'overloadScore': overloadScore,
        'notes': notes,
      };

  factory DayState.fromJson(Map<String, dynamic> j) => DayState(
        date: DateTime.parse(j['date'] as String),
        energyLevel:
            EnergyLevel.values.byName(j['energyLevel'] as String? ?? 'medium'),
        capacityMinutes: j['capacityMinutes'] as int? ?? 600,
        bufferMinutes: j['bufferMinutes'] as int? ?? 60,
        disruptionCount: j['disruptionCount'] as int? ?? 0,
        carryOverCount: j['carryOverCount'] as int? ?? 0,
        overloadScore: (j['overloadScore'] as num?)?.toDouble() ?? 0.0,
        notes: j['notes'] as String?,
      );

  factory DayState.fresh(DateTime date) => DayState(date: date);
}
