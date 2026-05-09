import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../core/theme/app_theme.dart';
import '../models/inbox_item.dart';
import '../models/scheduled_item.dart';

class HomeCarryOverCard extends StatelessWidget {
  final List<ScheduledItem> carryOverItems;
  final int carryOverCount;
  final List<InboxItem> unscheduledItems;
  final int unscheduledCount;

  const HomeCarryOverCard({
    super.key,
    required this.carryOverItems,
    required this.carryOverCount,
    required this.unscheduledItems,
    required this.unscheduledCount,
  });

  @override
  Widget build(BuildContext context) {
    final hasItems = carryOverItems.isNotEmpty || unscheduledItems.isNotEmpty;
    if (!hasItems && carryOverCount == 0 && unscheduledCount == 0) {
      return const SizedBox.shrink();
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBF0),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
            color: AppColors.warning.withValues(alpha: 0.25), width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.arrow_forward_rounded,
                  size: 14, color: AppColors.warning),
              const SizedBox(width: 6),
              Text(
                'הועברו ולא שובצו',
                style: GoogleFonts.outfit(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const Spacer(),
              Text(
                'מאתמול: $carryOverCount  •  לא שובץ: $unscheduledCount',
                style: GoogleFonts.outfit(
                  fontSize: 11,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
          if (hasItems) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                ...carryOverItems.map((i) => _Tag(label: i.title)),
                ...unscheduledItems.map((i) => _Tag(label: i.title)),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  final String label;
  const _Tag({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: GoogleFonts.outfit(
          fontSize: 11,
          fontWeight: FontWeight.w500,
          color: const Color(0xFFC68B00),
        ),
      ),
    );
  }
}
