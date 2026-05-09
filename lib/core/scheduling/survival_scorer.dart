import '../../models/day_state.dart';
import '../../models/scheduled_item.dart';
import '../../models/task.dart';

/// Context that the static model scores cannot know about.
/// Passed into [SurvivalScorer.score] alongside the item's base score.
class ScoringContext {
  /// Consecutive days this habit was completed (0 if item is not a habit).
  final int habitStreak;

  /// How many times this specific item has been deferred / carried over.
  final int timesCarriedOver;

  /// Current day planned / available ratio (0.0–1.0).
  final double dayLoadRatio;

  /// Overall energy level of the day.
  final EnergyLevel dayEnergy;

  /// True when the item's energy type matches the day's energy.
  /// e.g. deep-work task on a high-energy day → good match.
  final bool energyMatches;

  const ScoringContext({
    this.habitStreak = 0,
    this.timesCarriedOver = 0,
    this.dayLoadRatio = 0.5,
    this.dayEnergy = EnergyLevel.medium,
    this.energyMatches = false,
  });

  /// Neutral context — used when no extra information is available.
  static const neutral = ScoringContext();
}

/// Computes dynamic survival scores.
///
/// The static [survivalScore] stored on [Task] / [RoutineBlock] is a
/// good baseline, but it ignores real-world context:
///   - a habit with a 30-day streak deserves extra protection
///   - an item deferred 3 times in a row is probably a bad fit — rank lower
///   - on an overloaded day, soft items should lose priority even faster
///
/// This class adds context-aware adjustments on top of the item's base score.
/// It is a pure static utility — no state, no side effects.
class SurvivalScorer {
  SurvivalScorer._();

  // Score bounds
  static const int _min = 0;
  static const int _max = 25;

  // Streak: +1 per 7-day segment, capped at +4
  static const int _streakBonusPerSegment = 1;
  static const int _streakSegmentDays = 7;
  static const int _maxStreakBonus = 4;

  // Carry-over: -2 per deferral, capped at -8
  static const int _carryOverPenaltyPerCount = 2;
  static const int _maxCarryOverPenalty = 8;

  // Overload: soft items -2 when day load > 80%
  static const double _overloadThreshold = 0.8;
  static const int _overloadSoftPenalty = 2;

  // Energy: matching item type to day level gives +1
  static const int _energyMatchBonus = 1;

  // High energy day: deep/creative work gets extra +1
  static const int _highEnergyDeepBonus = 1;

  /// Returns a context-aware survival score for [item].
  ///
  /// [baseScore] is the static score from the source model
  /// (Task.survivalScore, RoutineBlock.survivalScore, etc.).
  /// [ctx] provides runtime context for adjustments.
  static int score({
    required ScheduledItem item,
    required int baseScore,
    ScoringContext ctx = ScoringContext.neutral,
  }) {
    int s = baseScore;

    // ── Locked items are always maximum priority ───────────────────────────
    if (item.isLocked) return _max;

    // ── Habit streak bonus ─────────────────────────────────────────────────
    if (item.sourceType == ScheduledSourceType.habit && ctx.habitStreak > 0) {
      final segments = ctx.habitStreak ~/ _streakSegmentDays;
      s += (segments * _streakBonusPerSegment).clamp(0, _maxStreakBonus);
    }

    // ── Carry-over penalty ─────────────────────────────────────────────────
    if (ctx.timesCarriedOver > 0) {
      final penalty = ctx.timesCarriedOver * _carryOverPenaltyPerCount;
      s -= penalty.clamp(0, _maxCarryOverPenalty);
    }

    // ── Overload penalty for soft items ────────────────────────────────────
    if (ctx.dayLoadRatio > _overloadThreshold) {
      final isSoftTask = item.flexibility == TaskFlexibility.soft;
      final isSoftHabit = item.sourceType == ScheduledSourceType.habit;
      if (isSoftTask || isSoftHabit) {
        s -= _overloadSoftPenalty;
      }
    }

    // ── Energy match bonus ─────────────────────────────────────────────────
    if (ctx.energyMatches) {
      s += _energyMatchBonus;
      // Extra bonus: deep/creative work on a high-energy day
      if (ctx.dayEnergy == EnergyLevel.high) {
        s += _highEnergyDeepBonus;
      }
    }

    // ── Low energy day: de-prioritise deep work ────────────────────────────
    if (ctx.dayEnergy == EnergyLevel.low) {
      final isDeepWork = item.sourceType == ScheduledSourceType.task &&
          (item.flexibility == TaskFlexibility.soft ||
              item.flexibility == TaskFlexibility.medium);
      if (isDeepWork && !item.isLocked) {
        s -= 1;
      }
    }

    return s.clamp(_min, _max);
  }

  /// Convenience: checks whether the day energy matches the item's energy type.
  ///
  /// Rule: high energy → deep/creative work fits; low energy → admin/light fits.
  static bool energyMatches({
    required EnergyType? itemEnergyType,
    required EnergyLevel dayEnergy,
  }) {
    if (itemEnergyType == null) return false;
    switch (dayEnergy) {
      case EnergyLevel.high:
        return itemEnergyType == EnergyType.deep ||
            itemEnergyType == EnergyType.creative;
      case EnergyLevel.medium:
        return itemEnergyType == EnergyType.social ||
            itemEnergyType == EnergyType.light;
      case EnergyLevel.low:
        return itemEnergyType == EnergyType.admin ||
            itemEnergyType == EnergyType.light;
    }
  }

  /// Builds a [ScoringContext] from the available runtime data.
  static ScoringContext buildContext({
    required int habitStreak,
    required int timesCarriedOver,
    required double dayLoadRatio,
    required EnergyLevel dayEnergy,
    EnergyType? itemEnergyType,
  }) =>
      ScoringContext(
        habitStreak: habitStreak,
        timesCarriedOver: timesCarriedOver,
        dayLoadRatio: dayLoadRatio,
        dayEnergy: dayEnergy,
        energyMatches: energyMatches(
          itemEnergyType: itemEnergyType,
          dayEnergy: dayEnergy,
        ),
      );
}
