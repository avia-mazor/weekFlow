import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../core/theme/app_theme.dart';
import '../models/scheduled_item.dart';
import '../models/task.dart';

class HomeMustDoCard extends StatelessWidget {
  final List<ScheduledItem> mustDoItems;
  final int completedCount;

  const HomeMustDoCard({
    super.key,
    required this.mustDoItems,
    required this.completedCount,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [AppColors.cardShadow],
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Left orange bar
            Container(
              width: 4,
              decoration: const BoxDecoration(
                color: AppColors.task,
                borderRadius: BorderRadius.only(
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
                    // Header
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'חייב היום',
                          style: GoogleFonts.outfit(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.task,
                            letterSpacing: 0.2,
                          ),
                        ),
                        Text(
                          '${mustDoItems.length} פריטים',
                          style: GoogleFonts.outfit(
                            fontSize: 11,
                            color: AppColors.textTertiary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (mustDoItems.isEmpty)
                      Text(
                        'אין פריטי חובה מוגדרים להיום',
                        style: GoogleFonts.outfit(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      )
                    else
                      ...mustDoItems.map((item) {
                        final done =
                            item.status == ScheduledStatus.completed;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Row(
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  color: done
                                      ? AppColors.textTertiary
                                      : AppColors.task,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  item.title,
                                  style: GoogleFonts.outfit(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                    color: done
                                        ? AppColors.textSecondary
                                        : AppColors.textPrimary,
                                    decoration: done
                                        ? TextDecoration.lineThrough
                                        : null,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              _ItemBadge(item: item, done: done),
                            ],
                          ),
                        );
                      }),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ItemBadge extends StatelessWidget {
  final ScheduledItem item;
  final bool done;

  const _ItemBadge({required this.item, required this.done});

  @override
  Widget build(BuildContext context) {
    if (done) return const SizedBox.shrink();

    if (item.flexibility == TaskFlexibility.hard || item.isLocked) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: AppColors.primaryLight,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          'קבוע',
          style: GoogleFonts.outfit(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: AppColors.primary,
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.taskLight,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        '${item.durationMinutes} דק׳',
        style: GoogleFonts.outfit(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: AppColors.task,
        ),
      ),
    );
  }
}
