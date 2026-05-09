import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/services/widget_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/date_helper.dart';
import '../../models/scheduled_item.dart';
import '../../providers/home_provider.dart';
import '../../providers/schedule_provider.dart';
import '../../widgets/home_carryover_card.dart';
import '../../widgets/home_must_do_card.dart';
import '../../widgets/home_next_block_card.dart';
import '../../widgets/home_today_summary.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final summary = ref.watch(homeSummaryProvider(today));

    // Keep home screen widget in sync
    ref.listen(homeSummaryProvider(today), (_, s) {
      WidgetService.update(
        currentItem: s.currentItem,
        nextItem: s.nextItem,
        dateLabel: DateHelper.formatDateFull(today),
      );
    });

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
              sliver: SliverToBoxAdapter(
                child: HomeTodaySummary(
                  greeting: _greeting(now),
                  dateLabel: DateHelper.formatDateFull(today),
                  progress: summary.dayProgress,
                  overloadLabel: summary.overloadLabel,
                ),
              ),
            ),
            if (summary.encouragement != null)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                sliver: SliverToBoxAdapter(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: AppColors.habitLight,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.habit.withOpacity(0.2)),
                    ),
                    child: Text(
                      summary.encouragement!,
                      style: GoogleFonts.outfit(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.habit,
                      ),
                    ),
                  ),
                ),
              ),
            if (summary.reminderHints.isNotEmpty)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                sliver: SliverToBoxAdapter(
                  child: _ReminderCard(hints: summary.reminderHints),
                ),
              ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
              sliver: SliverToBoxAdapter(
                child: _QuickActions(
                  onAddTask: () => context.push('/add-task?date=${today.toIso8601String()}'),
                  onSaveDay: () => _onSaveMyDay(context, ref, today),
                  onOpenFull: () => context.push('/today'),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
              sliver: SliverToBoxAdapter(
                child: HomeNextBlockCard(
                  currentItem: summary.currentItem,
                  nextItem: summary.nextItem,
                  onOpenDay: () => context.push('/today'),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
              sliver: SliverToBoxAdapter(
                child: HomeMustDoCard(
                  mustDoItems: summary.mustDoItems,
                  completedCount: summary.completedMustDo,
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
              sliver: SliverToBoxAdapter(
                child: HomeCarryOverCard(
                  carryOverItems: summary.carryOverItems,
                  carryOverCount: summary.carryOverCount,
                  unscheduledItems: summary.unscheduledItems,
                  unscheduledCount: summary.unscheduledCount,
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
              sliver: SliverToBoxAdapter(
                child: _CompactTimeline(items: summary.compactTimeline),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 20)),
          ],
        ),
      ),
    );
  }

  String _greeting(DateTime now) {
    final h = now.hour;
    if (h < 12) return 'בוקר טוב';
    if (h < 17) return 'צהריים טובים';
    if (h < 21) return 'ערב טוב';
    return 'לילה טוב';
  }

  void _onSaveMyDay(BuildContext context, WidgetRef ref, DateTime date) {
    final result = ref.read(scheduleProvider.notifier).saveMyDay(date);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(result.summary, style: GoogleFonts.outfit()),
        backgroundColor: AppColors.primary,
      ),
    );
  }
}

class _ReminderCard extends StatelessWidget {
  final List<String> hints;

  const _ReminderCard({required this.hints});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
            color: AppColors.primary.withValues(alpha: 0.15), width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: hints
            .map(
              (hint) => Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 3),
                      child: Icon(Icons.circle,
                          size: 5, color: AppColors.primary),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        hint,
                        style: GoogleFonts.outfit(
                          fontSize: 13,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            )
            .toList(),
      ),
    );
  }
}

class _CompactTimeline extends StatelessWidget {
  final List<ScheduledItem> items;

  const _CompactTimeline({required this.items});

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();

    final completedCount =
        items.where((i) => i.status == ScheduledStatus.completed).length;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [AppColors.cardShadow],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'היום שלך',
                style: GoogleFonts.outfit(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textSecondary,
                  letterSpacing: 0.2,
                ),
              ),
              Text(
                '$completedCount מתוך ${items.length} בוצעו',
                style: GoogleFonts.outfit(
                  fontSize: 11,
                  color: AppColors.textTertiary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ...items.map((item) {
            final done = item.status == ScheduledStatus.completed;
            final color = item.blockCategory?.color ?? AppColors.primary;
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                children: [
                  SizedBox(
                    width: 42,
                    child: Text(
                      item.startTime,
                      style: GoogleFonts.outfit(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: done ? AppColors.textTertiary : color,
                      ),
                    ),
                  ),
                  Container(
                    width: 3,
                    height: 20,
                    margin: const EdgeInsets.symmetric(horizontal: 8),
                    decoration: BoxDecoration(
                      color: done ? AppColors.textTertiary : color,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      item.title,
                      style: GoogleFonts.outfit(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: done
                            ? AppColors.textSecondary
                            : AppColors.textPrimary,
                        decoration:
                            done ? TextDecoration.lineThrough : null,
                      ),
                    ),
                  ),
                  if (done)
                    const Icon(Icons.check_circle_rounded,
                        size: 16, color: AppColors.success),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _QuickActions extends StatelessWidget {
  final VoidCallback onAddTask;
  final VoidCallback onSaveDay;
  final VoidCallback onOpenFull;

  const _QuickActions({
    required this.onAddTask,
    required this.onSaveDay,
    required this.onOpenFull,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _QuickActionButton(
            label: 'הוסף משימה',
            icon: Icons.add_rounded,
            bgColor: AppColors.primary,
            fgColor: Colors.white,
            onTap: onAddTask,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _QuickActionButton(
            label: 'הצל את היום',
            icon: Icons.auto_fix_high_rounded,
            bgColor: AppColors.primaryLight,
            fgColor: AppColors.primary,
            onTap: onSaveDay,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _QuickActionButton(
            label: 'לוח מלא',
            icon: Icons.calendar_today_rounded,
            bgColor: const Color(0xFFEDECEA),
            fgColor: AppColors.textSecondary,
            onTap: onOpenFull,
          ),
        ),
      ],
    );
  }
}

class _QuickActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color bgColor;
  final Color fgColor;
  final VoidCallback onTap;

  const _QuickActionButton({
    required this.label,
    required this.icon,
    required this.bgColor,
    required this.fgColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 44,
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 16, color: fgColor),
            const SizedBox(width: 6),
            Text(
              label,
              style: GoogleFonts.outfit(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: fgColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
