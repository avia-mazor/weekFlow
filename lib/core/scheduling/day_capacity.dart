import '../../models/scheduled_item.dart';

/// Defines the capacity constraints for a single day.
///
/// The engine uses this to decide whether it can accommodate more items,
/// and to gate [insertCarryOver] so tomorrow's schedule isn't overloaded.
class DayCapacity {
  /// Day window start (inclusive), default 06:00.
  final int dayStartHour;

  /// Day window end (exclusive), default 23:00.
  final int dayEndHour;

  /// Maximum fraction of the day that should be planned, default 0.80.
  /// Keeps at least 20% of the window unplanned (buffer + breathing room).
  final double maxLoadRatio;

  /// Hard minimum of unplanned minutes regardless of [maxLoadRatio].
  final int bufferMinutes;

  /// Maximum minutes of cognitively demanding (deep-work) items per day.
  final int deepWorkMaxMinutes;

  const DayCapacity({
    this.dayStartHour = 6,
    this.dayEndHour = 23,
    this.maxLoadRatio = 0.80,
    this.bufferMinutes = 60,
    this.deepWorkMaxMinutes = 180,
  });

  /// Standard default for a regular work day.
  static const standard = DayCapacity();

  /// Lighter capacity for a low-energy or recovery day.
  static const light = DayCapacity(
    maxLoadRatio: 0.60,
    bufferMinutes: 120,
    deepWorkMaxMinutes: 60,
  );

  // ── Computed limits ───────────────────────────────────────────────────────

  /// Total minutes in the day window (e.g. 17 * 60 = 1020).
  int get totalMinutes => (dayEndHour - dayStartHour) * 60;

  /// Hard ceiling: planned minutes must not exceed this.
  int get maxPlannedMinutes =>
      ((totalMinutes * maxLoadRatio).floor() - bufferMinutes).clamp(0, totalMinutes);

  // ── Queries ───────────────────────────────────────────────────────────────

  /// Sum of active planned minutes in [items].
  int plannedMinutes(List<ScheduledItem> items) => items
      .where((i) => i.isActive)
      .fold<int>(0, (sum, i) => sum + i.durationMinutes);

  /// Remaining minutes that can still be planned.
  int availableMinutes(List<ScheduledItem> items) =>
      (maxPlannedMinutes - plannedMinutes(items)).clamp(0, totalMinutes);

  /// Whether [minutes] more minutes can fit without exceeding capacity.
  bool canAccommodate(int minutes, List<ScheduledItem> items) =>
      availableMinutes(items) >= minutes;

  /// 0.0–1.0 ratio of planned vs total window.
  double loadRatio(List<ScheduledItem> items) =>
      (plannedMinutes(items) / totalMinutes).clamp(0.0, 1.0);

  /// True if the day would be considered overloaded (>80% of window planned).
  bool isOverloaded(List<ScheduledItem> items) =>
      loadRatio(items) > maxLoadRatio;

  /// True if adding [minutes] would push the day over the capacity ceiling.
  bool wouldOverload(int minutes, List<ScheduledItem> items) =>
      !canAccommodate(minutes, items);

  @override
  String toString() =>
      'DayCapacity(max=${maxPlannedMinutes}m, buffer=${bufferMinutes}m)';
}
