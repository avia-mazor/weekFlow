import 'package:flutter/foundation.dart';
import 'package:home_widget/home_widget.dart';

import '../../models/scheduled_item.dart';

class WidgetService {
  static const _appGroupId = 'com.example.weekly_routine';

  static Future<void> update({
    required ScheduledItem? currentItem,
    required ScheduledItem? nextItem,
    required String dateLabel,
  }) async {
    if (kIsWeb) return;

    try {
      await HomeWidget.setAppGroupId(_appGroupId);

      final item = currentItem ?? nextItem;
      final title = item?.title ?? 'אין בלוק מתוכנן';
      final time = item != null ? '${item.startTime} – ${item.endTime}' : '';
      final colorHex = item?.blockCategory?.color != null
          ? '#${item!.blockCategory!.color.toARGB32().toRadixString(16).substring(2).toUpperCase()}'
          : '#6C63FF';

      await HomeWidget.saveWidgetData<String>('widget_next_title', title);
      await HomeWidget.saveWidgetData<String>('widget_next_time', time);
      await HomeWidget.saveWidgetData<String>('widget_date', dateLabel);
      await HomeWidget.saveWidgetData<String>('widget_accent_color', colorHex);

      await HomeWidget.updateWidget(
        androidName: 'WeeklyWidgetProvider',
      );
    } catch (_) {
      // Widget not installed or platform not supported — silently ignore
    }
  }
}
