import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/theme/app_theme.dart';
import '../../providers/habit_analytics_provider.dart';

class HabitsScreen extends ConsumerWidget {
  const HabitsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final analytics = ref.watch(habitsAnalyticsProvider);
    final categories = analytics.categoryInsights.where((c) => c.plannedCount > 0).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'מעקב אוטומטי',
                      style: GoogleFonts.assistant(
                        fontSize: 26,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'המעקב נבנה אוטומטית מכל מה שיש בלו"ז',
                      style: GoogleFonts.assistant(
                        fontSize: 14,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 14),
                    _AnalyticsOverviewCard(analytics: analytics),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                child: Text(
                  'קטגוריות (14 ימים)',
                  style: GoogleFonts.assistant(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ),
            if (categories.isEmpty)
              SliverFillRemaining(
                child: Center(
                  child: Text(
                    'עדיין אין מספיק נתונים לניתוח',
                    style: GoogleFonts.assistant(
                      fontSize: 15,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              )
            else
              SliverList(
                delegate: SliverChildBuilderDelegate(
                  (ctx, i) => Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                    child: _CategoryInsightTile(insight: categories[i]),
                  ),
                  childCount: categories.length,
                ),
              ),
            const SliverToBoxAdapter(child: SizedBox(height: 24)),
          ],
        ),
      ),
    );
  }
}

class _AnalyticsOverviewCard extends StatelessWidget {
  final HabitsAnalyticsSummary analytics;

  const _AnalyticsOverviewCard({required this.analytics});

  @override
  Widget build(BuildContext context) {
    final freeHours = analytics.freeTimeMinutesToday / 60.0;
    final trendPercent = (analytics.overallTrendDelta * 100).round();
    final trendColor = trendPercent >= 0 ? AppColors.success : AppColors.error;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.insights_rounded,
                  size: 16, color: AppColors.textSecondary),
              const SizedBox(width: 6),
              Text(
                'סיכום ביצועים',
                style: GoogleFonts.assistant(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textSecondary,
                ),
              ),
              const Spacer(),
              Text(
                '${(analytics.overallCompletionRate * 100).round()}%',
                style: GoogleFonts.assistant(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'זמן חופשי היום (09:00-00:00): ${freeHours.toStringAsFixed(1)} ש׳',
            style: GoogleFonts.assistant(fontSize: 13, color: AppColors.textPrimary),
          ),
          const SizedBox(height: 4),
          Text(
            'מגמה מול 14 הימים הקודמים: ${trendPercent >= 0 ? '+' : ''}$trendPercent%',
            style: GoogleFonts.assistant(
              fontSize: 13,
              color: trendColor,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryInsightTile extends StatelessWidget {
  final HabitCategoryInsight insight;

  const _CategoryInsightTile({required this.insight});

  @override
  Widget build(BuildContext context) {
    final doneHours = insight.completedMinutes / 60.0;
    final missedHours = insight.missedMinutes / 60.0;
    final trend = (insight.trendDelta * 100).round();
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: insight.category.bgColor,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  insight.category.label,
                  style: GoogleFonts.assistant(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: insight.category.color,
                  ),
                ),
              ),
              const Spacer(),
              Text(
                '${(insight.completionRate * 100).round()}%',
                style: GoogleFonts.assistant(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'בוצע: ${doneHours.toStringAsFixed(1)} ש׳ | פספסת: ${missedHours.toStringAsFixed(1)} ש׳ | שיפור: ${trend >= 0 ? '+' : ''}$trend%',
            style: GoogleFonts.assistant(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: insight.completionRate,
              minHeight: 7,
              backgroundColor: AppColors.surfaceVariant,
              valueColor: AlwaysStoppedAnimation<Color>(insight.category.color),
            ),
          ),
        ],
      ),
    );
  }
}
