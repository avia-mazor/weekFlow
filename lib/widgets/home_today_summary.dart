import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../core/theme/app_theme.dart';
import 'progress_ring.dart';

class HomeTodaySummary extends StatelessWidget {
  final String greeting;
  final String dateLabel;
  final double progress;
  final String overloadLabel;

  const HomeTodaySummary({
    super.key,
    required this.greeting,
    required this.dateLabel,
    required this.progress,
    required this.overloadLabel,
  });

  @override
  Widget build(BuildContext context) {
    final overloadColor = switch (overloadLabel) {
      'עמוס' => AppColors.error,
      'בינוני' => AppColors.warning,
      _ => AppColors.habit,
    };

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [AppColors.cardShadow],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  greeting,
                  style: GoogleFonts.outfit(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  dateLabel,
                  style: GoogleFonts.outfit(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: overloadColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'עומס: $overloadLabel',
                    style: GoogleFonts.outfit(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: overloadColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
          ProgressRing(
            progress: progress,
            size: 62,
            strokeWidth: 6,
            color: AppColors.primary,
            child: Text(
              '${(progress * 100).round()}%',
              style: GoogleFonts.outfit(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
