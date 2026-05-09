import '../../models/scheduled_item.dart';

class InAppMessagesService {
  InAppMessagesService._();

  /// Builds concise, non-intrusive in-app hints for the home dashboard.
  static List<String> buildHints({
    required DateTime now,
    ScheduledItem? nextItem,
    required int remainingMustDo,
    required int carryOverCount,
    required int unscheduledCount,
  }) {
    final hints = <String>[];

    if (nextItem != null) {
      final minutesToNext = _toMinutes(nextItem.startTime) - _minutesOfDay(now);
      if (minutesToNext > 0 && minutesToNext <= 60) {
        hints.add('בעוד $minutesToNext דק׳ מתחיל "${nextItem.title}"');
      }
    }

    if (remainingMustDo > 0) {
      hints.add('נשארו $remainingMustDo פריטי חובה להיום');
    }

    if (carryOverCount > 0) {
      hints.add('$carryOverCount פריטים הגיעו מהיום הקודם');
    }

    if (unscheduledCount > 0) {
      hints.add('$unscheduledCount פריטים עדיין לא שובצו');
    }

    return hints.take(3).toList();
  }

  static int _toMinutes(String value) {
    final parts = value.split(':');
    return int.parse(parts[0]) * 60 + int.parse(parts[1]);
  }

  static int _minutesOfDay(DateTime dt) => dt.hour * 60 + dt.minute;
}
