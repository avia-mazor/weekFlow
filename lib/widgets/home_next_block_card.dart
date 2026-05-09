import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../core/theme/app_theme.dart';
import '../models/scheduled_item.dart';

class HomeNextBlockCard extends StatelessWidget {
  final ScheduledItem? currentItem;
  final ScheduledItem? nextItem;
  final VoidCallback onOpenDay;

  const HomeNextBlockCard({
    super.key,
    required this.currentItem,
    required this.nextItem,
    required this.onOpenDay,
  });

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final item = currentItem ?? nextItem;
    final isCurrent = currentItem != null;

    final title = item?.title ?? 'אין פריט מתוכנן כרגע';
    final timeRange =
        item != null ? '${item.startTime} – ${item.endTime}' : '--:--';
    final duration = item != null ? '${item.durationMinutes} דק׳' : '';
    final countdownText = item == null
        ? null
        : isCurrent
            ? 'נשארו ${_remainingLabel(currentItem!, now)}'
            : 'עוד ${_minutesUntilLabel(nextItem!.startTime, now)}';

    final accentColor = item?.blockCategory?.color ?? AppColors.primary;

    return GestureDetector(
      onTap: onOpenDay,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          boxShadow: const [AppColors.cardShadow],
        ),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Left accent bar
              Container(
                width: 4,
                decoration: BoxDecoration(
                  color: accentColor,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(16),
                    bottomLeft: Radius.circular(16),
                  ),
                ),
              ),
              // Content
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header row
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'הבלוק הבא',
                            style: GoogleFonts.outfit(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textTertiary,
                              letterSpacing: 0.3,
                            ),
                          ),
                          if (countdownText != null)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: AppColors.primaryLight,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                countdownText,
                                style: GoogleFonts.outfit(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      // Title + lock
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  title,
                                  style: GoogleFonts.outfit(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                    letterSpacing: -0.3,
                                  ),
                                ),
                                if (item != null) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    '$timeRange  •  $duration',
                                    style: GoogleFonts.outfit(
                                      fontSize: 12,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          if (item?.isLocked == true)
                            const Padding(
                              padding: EdgeInsets.only(top: 2),
                              child: Icon(Icons.lock_outline_rounded,
                                  size: 16, color: AppColors.textTertiary),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _remainingLabel(ScheduledItem item, DateTime now) {
    final start = _toMinutes(item.startTime);
    final end = _toMinutes(item.endTime);
    final normalizedEnd = end > start ? end : end + 1440;
    final remaining = (normalizedEnd - _minutesOfDay(now)).clamp(0, 1440);
    return _formatMinutes(remaining);
  }

  String _minutesUntilLabel(String startTime, DateTime now) {
    final diff = (_toMinutes(startTime) - _minutesOfDay(now)).clamp(0, 1440);
    return _formatMinutes(diff);
  }

  String _formatMinutes(num minutes) {
    if (minutes < 60) return '$minutes דק׳';
    final h = minutes ~/ 60;
    final m = minutes % 60;
    if (m == 0) return '$h ש׳';
    return '$h ש׳ $m דק׳';
  }

  int _toMinutes(String value) {
    final parts = value.split(':');
    return int.parse(parts[0]) * 60 + int.parse(parts[1]);
  }

  int _minutesOfDay(DateTime dt) => dt.hour * 60 + dt.minute;
}
