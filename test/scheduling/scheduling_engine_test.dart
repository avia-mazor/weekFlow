// ignore_for_file: lines_longer_than_80_chars
import 'package:flutter_test/flutter_test.dart';
import 'package:weekly_routine/core/scheduling/day_capacity.dart';
import 'package:weekly_routine/core/scheduling/scheduling_engine.dart';
import 'package:weekly_routine/core/scheduling/survival_scorer.dart';
import 'package:weekly_routine/models/day_state.dart';
import 'package:weekly_routine/models/fixed_event.dart';
import 'package:weekly_routine/models/habit.dart';
import 'package:weekly_routine/models/routine_block.dart';
import 'package:weekly_routine/models/scheduled_item.dart';
import 'package:weekly_routine/models/task.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Helpers
// ─────────────────────────────────────────────────────────────────────────────

final _today = DateTime(2026, 3, 9);
final _tomorrow = DateTime(2026, 3, 10);

ScheduledItem _item({
  required String id,
  required String startTime,
  required String endTime,
  int survivalScore = 5,
  bool isLocked = false,
  ScheduledStatus status = ScheduledStatus.scheduled,
  BlockCategory? blockCategory,
  TaskFlexibility? flexibility,
  ScheduledSourceType sourceType = ScheduledSourceType.task,
}) =>
    ScheduledItem(
      id: id,
      sourceType: sourceType,
      sourceId: id,
      date: _today,
      startTime: startTime,
      endTime: endTime,
      status: status,
      isLocked: isLocked,
      isAutoScheduled: true,
      survivalScore: survivalScore,
      title: id,
      blockCategory: blockCategory,
      flexibility: flexibility,
    );

Task _task({
  required String id,
  TaskPriority priority = TaskPriority.medium,
  TaskFlexibility flexibility = TaskFlexibility.soft,
  bool mustDoToday = false,
  int estimatedMinutes = 30,
  String? preferredTimeStart,
  String? preferredTimeEnd,
}) =>
    Task(
      id: id,
      title: id,
      estimatedMinutes: estimatedMinutes,
      priority: priority,
      flexibility: flexibility,
      mustDoToday: mustDoToday,
      createdAt: _today,
      preferredTimeStart: preferredTimeStart,
      preferredTimeEnd: preferredTimeEnd,
      dueDate: _today,
    );

RoutineBlock _block({
  required String id,
  required String startTime,
  int durationMinutes = 60,
  String flexibility = 'hard',
  String protectionLevel = 'high',
  BlockCategory category = BlockCategory.work,
}) =>
    RoutineBlock(
      id: id,
      title: id,
      category: category,
      startTime: startTime,
      durationMinutes: durationMinutes,
      flexibility: flexibility,
      protectionLevel: protectionLevel,
    );

FixedEvent _event({
  required String id,
  required String startTime,
  required String endTime,
}) =>
    FixedEvent(
      id: id,
      title: id,
      date: _today,
      startTime: startTime,
      endTime: endTime,
    );

// ─────────────────────────────────────────────────────────────────────────────
// Scenario 1 — buildDaySchedule: basic composition + sorting
// ─────────────────────────────────────────────────────────────────────────────

void main() {
  group('buildDaySchedule', () {
    test('returns items sorted by startTime', () {
      final items = SchedulingEngine.buildDaySchedule(
        date: _today,
        routineBlocks: [
          _block(id: 'work', startTime: '09:00', durationMinutes: 120),
          _block(id: 'morning', startTime: '07:00', durationMinutes: 60, category: BlockCategory.morning),
        ],
        tasks: [],
        events: [],
        habits: [],
      );

      expect(items.length, 2);
      expect(items.first.startTime, '07:00');
      expect(items.last.startTime, '09:00');
    });

    test('fixed events are locked and have highest survival score', () {
      final items = SchedulingEngine.buildDaySchedule(
        date: _today,
        routineBlocks: [],
        tasks: [],
        events: [_event(id: 'meeting', startTime: '10:00', endTime: '11:00')],
        habits: [],
      );

      expect(items.length, 1);
      expect(items.first.isLocked, isTrue);
      expect(items.first.survivalScore, 20); // events are always score=20
    });

    test('tasks are placed in free slots', () {
      final items = SchedulingEngine.buildDaySchedule(
        date: _today,
        routineBlocks: [
          _block(id: 'work', startTime: '09:00', durationMinutes: 120),
        ],
        tasks: [
          _task(id: 'myTask', estimatedMinutes: 30, preferredTimeStart: '09:00'),
        ],
        events: [],
        habits: [],
      );

      // The 09:00–11:00 block is taken; task should be placed after
      final taskItem = items.firstWhere((i) => i.sourceId == 'myTask');
      expect(taskItem.startTime.compareTo('11:00') >= 0, isTrue);
    });

    test('completed tasks are excluded from scheduling', () {
      final completedTask = _task(id: 'done').copyWith(completed: true);
      final items = SchedulingEngine.buildDaySchedule(
        date: _today,
        routineBlocks: [],
        tasks: [completedTask],
        events: [],
        habits: [],
      );

      expect(items.isEmpty, isTrue);
    });

    test('habits scheduled for the date are added when a slot exists', () {
      final habit = Habit(
        id: 'habitA',
        title: 'Read',
        category: HabitCategory.learning,
        targetDays: [_today.weekday % 7],
        createdAt: _today,
        minimumViableDurationMinutes: 20,
        idealTimeStart: '08:00',
      );

      final items = SchedulingEngine.buildDaySchedule(
        date: _today,
        routineBlocks: [],
        tasks: [],
        events: [],
        habits: [habit],
      );

      expect(items.any((i) => i.sourceType == ScheduledSourceType.habit), isTrue);
    });
  });

  // ─────────────────────────────────────────────────────────────────────────
  // Scenario 2 — detectConflicts
  // ─────────────────────────────────────────────────────────────────────────

  group('detectConflicts', () {
    test('detects overlapping items', () {
      final items = [
        _item(id: 'a', startTime: '09:00', endTime: '10:00'),
        _item(id: 'b', startTime: '09:30', endTime: '10:30'), // overlaps a
        _item(id: 'c', startTime: '10:00', endTime: '11:00'), // starts exactly when a ends — no overlap
      ];

      final conflicts = SchedulingEngine.detectConflicts(items);
      expect(conflicts.length, 2);
      expect(
        conflicts.any((c) => c.a.id == 'a' && c.b.id == 'b'),
        isTrue,
      );
      expect(
        conflicts.any((c) => c.a.id == 'b' && c.b.id == 'c'),
        isTrue,
      );
    });

    test('no conflicts when schedule is clean', () {
      final items = [
        _item(id: 'a', startTime: '08:00', endTime: '09:00'),
        _item(id: 'b', startTime: '09:00', endTime: '10:00'),
        _item(id: 'c', startTime: '10:00', endTime: '11:00'),
      ];

      expect(SchedulingEngine.detectConflicts(items), isEmpty);
    });

    test('cancelled / moved items are not included in conflict detection', () {
      final items = [
        _item(id: 'a', startTime: '09:00', endTime: '10:00'),
        _item(id: 'b', startTime: '09:30', endTime: '10:30', status: ScheduledStatus.moved),
      ];

      expect(SchedulingEngine.detectConflicts(items), isEmpty);
    });

    test('handles overnight intervals correctly', () {
      final items = [
        _item(id: 'sleep', startTime: '23:00', endTime: '07:00'),
        _item(id: 'lateTask', startTime: '23:30', endTime: '23:50'),
      ];

      final conflicts = SchedulingEngine.detectConflicts(items);
      expect(conflicts.length, 1);
      expect(conflicts.first.a.id, 'sleep');
      expect(conflicts.first.b.id, 'lateTask');
    });
  });

  // ─────────────────────────────────────────────────────────────────────────
  // Scenario 3 — rebalanceDay: high score survives, soft items move
  // ─────────────────────────────────────────────────────────────────────────

  group('rebalanceDay', () {
    test('higher-score item wins during conflict; lower-score item moves', () {
      final items = [
        _item(id: 'important', startTime: '09:00', endTime: '10:00', survivalScore: 15),
        _item(id: 'flexible', startTime: '09:30', endTime: '10:30', survivalScore: 3),
      ];

      final result = SchedulingEngine.rebalanceDay(items: items, date: _today);

      final keptIds = result.keptItems.map((i) => i.id).toSet();
      expect(keptIds.contains('important'), isTrue);
      final flexibleKept =
          result.keptItems.where((i) => i.id == 'flexible').toList();
      if (flexibleKept.isNotEmpty) {
        final important =
            result.keptItems.firstWhere((i) => i.id == 'important');
        expect(important.overlaps(flexibleKept.first), isFalse);
      } else {
        expect(result.movedItems.any((i) => i.id == 'flexible'), isTrue);
      }
    });

    test('locked items are never moved', () {
      final items = [
        _item(id: 'locked', startTime: '09:00', endTime: '10:00', isLocked: true, survivalScore: 5),
        _item(id: 'unlocked', startTime: '09:30', endTime: '10:30', survivalScore: 18),
      ];

      final result = SchedulingEngine.rebalanceDay(items: items, date: _today);

      expect(result.keptItems.any((i) => i.id == 'locked'), isTrue);
    });

    test('re-slots conflicting item within same day if possible', () {
      // Only two items, both 30 min. First at 09:00, second conflicts at 09:15.
      // There should be a free slot later in the day.
      final items = [
        _item(id: 'anchor', startTime: '09:00', endTime: '09:30', survivalScore: 10),
        _item(id: 'drifter', startTime: '09:15', endTime: '09:45', survivalScore: 4),
      ];

      final result = SchedulingEngine.rebalanceDay(items: items, date: _today);

      // drifter should still be in kept (re-slotted), not in moved
      final movedIds = result.movedItems.map((i) => i.id).toSet();
      expect(movedIds.contains('drifter'), isFalse);
    });

    test('provides human-readable explanations', () {
      final items = [
        _item(id: 'a', startTime: '10:00', endTime: '23:00', survivalScore: 15),
        _item(id: 'b', startTime: '10:00', endTime: '11:00', survivalScore: 3),
      ];

      final result = SchedulingEngine.rebalanceDay(items: items, date: _today);
      expect(result.explanations, isNotEmpty);
    });
  });

  // ─────────────────────────────────────────────────────────────────────────
  // Scenario 4 — saveMyDay: essentials only, preserves anchor blocks
  // ─────────────────────────────────────────────────────────────────────────

  group('saveMyDay', () {
    test('keeps locked items regardless of score', () {
      final items = [
        _item(id: 'locked', startTime: '07:00', endTime: '08:00', isLocked: true, survivalScore: 2),
        _item(id: 'low', startTime: '08:00', endTime: '09:00', survivalScore: 1),
      ];

      final result = SchedulingEngine.saveMyDay(items: items, date: _today);

      expect(result.keptItems.any((i) => i.id == 'locked'), isTrue);
    });

    test('keeps critical items (score >= 12)', () {
      final items = [
        _item(id: 'critical', startTime: '09:00', endTime: '10:00', survivalScore: 13),
        _item(id: 'low', startTime: '10:00', endTime: '11:00', survivalScore: 4),
      ];

      final result = SchedulingEngine.saveMyDay(items: items, date: _today);

      expect(result.keptItems.any((i) => i.id == 'critical'), isTrue);
      expect(result.movedItems.any((i) => i.id == 'low'), isTrue);
    });

    test('keeps one morning block even if score is low', () {
      final items = [
        _item(
          id: 'morning',
          startTime: '07:00',
          endTime: '08:00',
          survivalScore: 4,
          blockCategory: BlockCategory.morning,
        ),
        _item(id: 'low1', startTime: '14:00', endTime: '15:00', survivalScore: 2),
        _item(id: 'low2', startTime: '15:00', endTime: '16:00', survivalScore: 2),
      ];

      final result = SchedulingEngine.saveMyDay(items: items, date: _today);

      expect(result.keptItems.any((i) => i.id == 'morning'), isTrue);
    });

    test('moves low-priority items to tomorrow', () {
      final items = [
        _item(id: 'noise1', startTime: '10:00', endTime: '11:00', survivalScore: 2),
        _item(id: 'noise2', startTime: '11:00', endTime: '12:00', survivalScore: 2),
      ];

      final result = SchedulingEngine.saveMyDay(items: items, date: _today);

      expect(result.movedItems.length, equals(items.length));
      for (final moved in result.movedItems) {
        expect(moved.status, ScheduledStatus.moved);
        expect(moved.movedFromDate, _today);
      }
    });

    test('summary explanation is first in the list', () {
      final result = SchedulingEngine.saveMyDay(items: [], date: _today);
      expect(result.explanations.first, contains('נשמרו'));
    });
  });

  // ─────────────────────────────────────────────────────────────────────────
  // Scenario 5 — insertCarryOver: capacity gate + priority ordering
  // ─────────────────────────────────────────────────────────────────────────

  group('insertCarryOver', () {
    test('inserts up to maxCarryOver items', () {
      final moved = List.generate(
        5,
        (i) => _item(
          id: 'moved$i',
          startTime: '${10 + i}:00',
          endTime: '${10 + i}:30',
          survivalScore: 8,
        ).copyWith(date: _today, status: ScheduledStatus.moved),
      );

      final result = SchedulingEngine.insertCarryOver(
        movedItems: moved,
        tomorrowItems: [],
        tomorrow: _tomorrow,
        maxCarryOver: 3,
      );

      final carryOvers = result.where((i) => i.date == _tomorrow).toList();
      expect(carryOvers.length, lessThanOrEqualTo(3));
    });

    test('does not insert if tomorrow is already full', () {
      // Fill tomorrow from 06:00 to 22:30 — leaves almost no room
      final fullDay = [
        _item(id: 'full', startTime: '06:00', endTime: '22:30'),
      ].map((i) => i.copyWith(date: _tomorrow)).toList();

      final moved = [
        _item(id: 'carry', startTime: '09:00', endTime: '10:00', survivalScore: 10)
            .copyWith(date: _today, status: ScheduledStatus.moved),
      ];

      // Standard capacity: totalMinutes=1020, maxPlanned≈756 (80%-60min buffer)
      // fullDay uses 990 min which exceeds 756 → capacity says no
      final result = SchedulingEngine.insertCarryOver(
        movedItems: moved,
        tomorrowItems: fullDay,
        tomorrow: _tomorrow,
        capacity: DayCapacity.standard,
      );

      final inserted = result.where((i) => i.date == _tomorrow && i.id == 'carry').length;
      expect(inserted, 0);
    });

    test('inserts higher-score items first when there is limited space', () {
      // Two items but only space for one (cap at 1)
      final moved = [
        _item(id: 'low', startTime: '14:00', endTime: '14:30', survivalScore: 3)
            .copyWith(date: _today, status: ScheduledStatus.moved),
        _item(id: 'high', startTime: '15:00', endTime: '15:30', survivalScore: 12)
            .copyWith(date: _today, status: ScheduledStatus.moved),
      ];

      final result = SchedulingEngine.insertCarryOver(
        movedItems: moved,
        tomorrowItems: [],
        tomorrow: _tomorrow,
        maxCarryOver: 1,
      );

      final inserted = result.where((i) => i.date == _tomorrow).toList();
      expect(inserted.length, 1);
      expect(inserted.first.sourceId, 'high');
    });

    test('inserted items have correct date and scheduled status', () {
      final moved = [
        _item(id: 'carry', startTime: '10:00', endTime: '10:30', survivalScore: 8)
            .copyWith(date: _today, status: ScheduledStatus.moved),
      ];

      final result = SchedulingEngine.insertCarryOver(
        movedItems: moved,
        tomorrowItems: [],
        tomorrow: _tomorrow,
      );

      final item = result.firstWhere((i) => i.sourceId == 'carry');
      expect(item.date, _tomorrow);
      expect(item.status, ScheduledStatus.scheduled);
      expect(item.movedFromDate, _today);
    });
  });

  // ─────────────────────────────────────────────────────────────────────────
  // Scenario 6 — protectRoutine: anchor blocks become locked
  // ─────────────────────────────────────────────────────────────────────────

  group('protectRoutine', () {
    test('morning and evening blocks become locked', () {
      final items = [
        _item(id: 'morning', startTime: '07:00', endTime: '08:00',
            blockCategory: BlockCategory.morning, isLocked: false),
        _item(id: 'evening', startTime: '20:00', endTime: '21:00',
            blockCategory: BlockCategory.evening, isLocked: false),
        _item(id: 'task', startTime: '10:00', endTime: '11:00', isLocked: false),
      ];

      final result = SchedulingEngine.protectRoutine(items);

      expect(result.firstWhere((i) => i.id == 'morning').isLocked, isTrue);
      expect(result.firstWhere((i) => i.id == 'evening').isLocked, isTrue);
      expect(result.firstWhere((i) => i.id == 'task').isLocked, isFalse);
    });

    test('work, study, and sleep blocks are also locked', () {
      final items = [
        _item(id: 'work', startTime: '09:00', endTime: '17:00',
            blockCategory: BlockCategory.work, isLocked: false),
        _item(id: 'study', startTime: '17:00', endTime: '18:00',
            blockCategory: BlockCategory.study, isLocked: false),
        _item(id: 'sleep', startTime: '22:00', endTime: '23:00',
            blockCategory: BlockCategory.sleep, isLocked: false),
      ];

      final result = SchedulingEngine.protectRoutine(items);

      for (final item in result) {
        expect(item.isLocked, isTrue);
      }
    });
  });

  // ─────────────────────────────────────────────────────────────────────────
  // Scenario 7 — SurvivalScorer: context adjustments
  // ─────────────────────────────────────────────────────────────────────────

  group('SurvivalScorer', () {
    test('locked items always return max score', () {
      final item = _item(id: 'locked', startTime: '09:00', endTime: '10:00',
          isLocked: true, survivalScore: 2);
      final scored = SurvivalScorer.score(
        item: item,
        baseScore: 2,
        ctx: ScoringContext.neutral,
      );
      expect(scored, 25);
    });

    test('habit streak adds bonus up to +4', () {
      final item = _item(
        id: 'habit',
        startTime: '08:00',
        endTime: '08:30',
        sourceType: ScheduledSourceType.habit,
        survivalScore: 6,
      );

      final ctxLow = ScoringContext(habitStreak: 6);  // < 7 days → no bonus
      final ctxMed = ScoringContext(habitStreak: 14); // 2 segments → +2
      final ctxHigh = ScoringContext(habitStreak: 35); // 5 segments → capped +4

      expect(SurvivalScorer.score(item: item, baseScore: 6, ctx: ctxLow), 6);
      expect(SurvivalScorer.score(item: item, baseScore: 6, ctx: ctxMed), 8);
      expect(SurvivalScorer.score(item: item, baseScore: 6, ctx: ctxHigh), 10);
    });

    test('carry-over penalty reduces score', () {
      final item = _item(id: 'moved', startTime: '10:00', endTime: '11:00', survivalScore: 10);

      final ctx1 = ScoringContext(timesCarriedOver: 1); // -2
      final ctx3 = ScoringContext(timesCarriedOver: 3); // -6

      expect(SurvivalScorer.score(item: item, baseScore: 10, ctx: ctx1), 8);
      expect(SurvivalScorer.score(item: item, baseScore: 10, ctx: ctx3), 4);
    });

    test('soft items lose points on overloaded day', () {
      final item = _item(
        id: 'soft',
        startTime: '14:00',
        endTime: '15:00',
        survivalScore: 6,
        flexibility: TaskFlexibility.soft,
      );

      final overloaded = ScoringContext(dayLoadRatio: 0.9);
      final normal = ScoringContext(dayLoadRatio: 0.5);

      expect(SurvivalScorer.score(item: item, baseScore: 6, ctx: overloaded), 4);
      expect(SurvivalScorer.score(item: item, baseScore: 6, ctx: normal), 6);
    });

    test('energy match gives +1 bonus', () {
      final item = _item(id: 'task', startTime: '10:00', endTime: '11:00', survivalScore: 8);

      final ctx = ScoringContext(energyMatches: true, dayEnergy: EnergyLevel.medium);
      expect(SurvivalScorer.score(item: item, baseScore: 8, ctx: ctx), 9);
    });

    test('score is clamped between 0 and 25', () {
      final item = _item(id: 'x', startTime: '10:00', endTime: '11:00', survivalScore: 0,
          flexibility: TaskFlexibility.soft);
      final heavyCtx = ScoringContext(timesCarriedOver: 10, dayLoadRatio: 0.9);

      expect(SurvivalScorer.score(item: item, baseScore: 0, ctx: heavyCtx), 0);
    });
  });

  // ─────────────────────────────────────────────────────────────────────────
  // Scenario 8 — DayCapacity: capacity math
  // ─────────────────────────────────────────────────────────────────────────

  group('DayCapacity', () {
    test('totalMinutes is correct for standard 06:00–23:00 window', () {
      expect(DayCapacity.standard.totalMinutes, 17 * 60); // 1020
    });

    test('canAccommodate returns false when items fill the day', () {
      // Fill 13h (780 min) — exceeds maxPlannedMinutes (≈756)
      final fullItems = [
        _item(id: 'big', startTime: '06:00', endTime: '19:00'), // 780 min
      ];
      expect(DayCapacity.standard.canAccommodate(30, fullItems), isFalse);
    });

    test('canAccommodate returns true on empty day', () {
      expect(DayCapacity.standard.canAccommodate(60, []), isTrue);
    });

    test('loadRatio stays within 0.0–1.0', () {
      final ratio = DayCapacity.standard.loadRatio([]);
      expect(ratio, 0.0);
    });
  });
}
