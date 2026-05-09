import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:uuid/uuid.dart';


import '../../core/theme/app_theme.dart';
import '../../core/utils/date_helper.dart';
import '../../models/routine_block.dart';
import '../../models/routine_template.dart';
import '../../providers/habits_provider.dart';
import '../../providers/tasks_provider.dart';
import '../../providers/schedule_provider.dart';
import '../../providers/templates_provider.dart';
import '../../providers/habit_logs_provider.dart';

class WeekScreen extends ConsumerStatefulWidget {
  const WeekScreen({super.key});

  @override
  ConsumerState<WeekScreen> createState() => _WeekScreenState();
}

class _WeekScreenState extends ConsumerState<WeekScreen> {
  late DateTime _weekStart;
  static const _uuid = Uuid();

  @override
  void initState() {
    super.initState();
    _weekStart = DateHelper.startOfWeek(DateTime.now());
  }

  void _prevWeek() =>
      setState(() => _weekStart = _weekStart.subtract(const Duration(days: 7)));
  void _nextWeek() =>
      setState(() => _weekStart = _weekStart.add(const Duration(days: 7)));

  void _showDayDetail(
      BuildContext context, DateTime day, List<RoutineBlock> blocks) {
    final templates = ref.read(templatesProvider);
    final applicableTemplates = templates
        .where((t) => t.applicableDays.contains(DateHelper.toZeroBased(day.weekday)))
        .toList();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        minChildSize: 0.4,
        maxChildSize: 0.9,
        expand: false,
        builder: (_, scrollController) => Column(
          children: [
            // Handle
            Container(
              margin: const EdgeInsets.only(top: 12, bottom: 8),
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      DateHelper.formatDateFull(day),
                      style: GoogleFonts.outfit(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  if (applicableTemplates.isNotEmpty)
                    GestureDetector(
                      onTap: () {
                        Navigator.pop(ctx);
                        _showCreateTemplateForDay(context, day);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: AppColors.primaryLight,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.edit_outlined,
                                size: 14, color: AppColors.primary),
                            const SizedBox(width: 4),
                            Text(
                              'ערוך תבנית',
                              style: GoogleFonts.outfit(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const Divider(height: 1, color: AppColors.border),
            // Block list
            Expanded(
              child: blocks.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.calendar_today_outlined,
                              size: 40, color: AppColors.textTertiary),
                          const SizedBox(height: 8),
                          Text(
                            'אין לוז קבוע ליום זה',
                            style: GoogleFonts.outfit(
                              fontSize: 14,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 12),
                          GestureDetector(
                            onTap: () {
                              Navigator.pop(ctx);
                              _showCreateTemplateForDay(context, day);
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 8),
                              decoration: BoxDecoration(
                                color: AppColors.primary,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                'הוסף תבנית',
                                style: GoogleFonts.outfit(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    )
                  : ListView.separated(
                      controller: scrollController,
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                      itemCount: blocks.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (_, i) {
                        final b = blocks[i];
                        return Container(
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: const [AppColors.cardShadowSm],
                          ),
                          child: IntrinsicHeight(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Container(
                                  width: 4,
                                  decoration: BoxDecoration(
                                    color: b.category.color,
                                    borderRadius: const BorderRadius.only(
                                      topLeft: Radius.circular(12),
                                      bottomLeft: Radius.circular(12),
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.fromLTRB(
                                        12, 10, 12, 10),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                b.title,
                                                style: GoogleFonts.outfit(
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.w600,
                                                  color: AppColors.textPrimary,
                                                ),
                                              ),
                                              if (b.notes != null) ...[
                                                const SizedBox(height: 2),
                                                Text(
                                                  b.notes!,
                                                  style: GoogleFonts.outfit(
                                                    fontSize: 11,
                                                    color:
                                                        AppColors.textSecondary,
                                                  ),
                                                ),
                                              ],
                                              const SizedBox(height: 2),
                                              Text(
                                                b.timeRange,
                                                style: GoogleFonts.outfit(
                                                  fontSize: 11,
                                                  color: AppColors.textTertiary,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 8, vertical: 3),
                                          decoration: BoxDecoration(
                                            color: b.category.bgColor,
                                            borderRadius:
                                                BorderRadius.circular(8),
                                          ),
                                          child: Text(
                                            b.category.label,
                                            style: GoogleFonts.outfit(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                              color: b.category.color,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  void _showCreateTemplateForDay(BuildContext context, DateTime day) {
    final titleController = TextEditingController();
    final dayIndex = DateHelper.toZeroBased(day.weekday);
    final templates = ref.read(templatesProvider);

    final dayTemplate = _findDailyTemplate(templates, dayIndex);

    if (dayTemplate != null) {
      titleController.text = dayTemplate.title;
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(ctx).viewInsets.bottom,
          left: 20,
          right: 20,
          top: 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'תבנית ל${DateHelper.dayName(day.weekday)}',
              style: GoogleFonts.outfit(
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: titleController,
              autofocus: true,
              textDirection: TextDirection.rtl,
              decoration: const InputDecoration(
                hintText: 'שם התבנית',
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () async {
                  final title = titleController.text.trim();
                  if (title.isEmpty) return;

                  if (dayTemplate == null) {
                    await ref.read(templatesProvider.notifier).add(
                          RoutineTemplate(
                            id: _uuid.v4(),
                            title: title,
                            applicableDays: [dayIndex],
                            blocks: _buildBaseWorkdayBlocks(),
                          ),
                        );
                  } else {
                    await ref.read(templatesProvider.notifier).update(
                          dayTemplate.copyWith(title: title),
                        );
                  }

                  ref.read(scheduleProvider.notifier).invalidateDate(day);

                  if (!ctx.mounted) return;
                  Navigator.pop(ctx);
                  final updatedTemplates = ref.read(templatesProvider);
                  final updatedDayTemplate =
                      _findDailyTemplate(updatedTemplates, dayIndex);
                  if (updatedDayTemplate != null) {
                    _showEditDailyTemplate(context, day, updatedDayTemplate);
                  }
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        dayTemplate == null
                            ? 'נוצרה תבנית ליום הזה. אפשר להוסיף בלוקים במסך תבניות.'
                            : 'התבנית של היום עודכנה.',
                        style: GoogleFonts.outfit(),
                      ),
                    ),
                  );
                },
                child: Text(dayTemplate == null
                    ? 'צור תבנית ליום הזה'
                    : 'עדכן תבנית ליום הזה'),
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  RoutineTemplate? _findDailyTemplate(List<RoutineTemplate> templates, int dayIndex) {
    for (final t in templates) {
      if (t.applicableDays.length == 1 && t.applicableDays.first == dayIndex) {
        return t;
      }
    }
    return null;
  }

  void _showEditDailyTemplate(
      BuildContext context, DateTime day, RoutineTemplate template) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setStateSheet) {
          final currentTemplates = ref.read(templatesProvider);
          final current = currentTemplates.firstWhere(
            (t) => t.id == template.id,
            orElse: () => template,
          );

          Future<void> deleteBlock(String blockId) async {
            final updatedBlocks =
                current.blocks.where((b) => b.id != blockId).toList();
            await ref
                .read(templatesProvider.notifier)
                .update(current.copyWith(blocks: updatedBlocks));
            ref.read(scheduleProvider.notifier).invalidateDate(day);
            setStateSheet(() {});
          }

          return Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(ctx).viewInsets.bottom,
              left: 20,
              right: 20,
              top: 20,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'עריכת תבנית יומית: ${DateHelper.dayName(day.weekday)}',
                  style: GoogleFonts.outfit(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'אפשר למחוק בלוקים מהתבנית של היום',
                  style: GoogleFonts.outfit(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 12),
                if (current.blocks.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Text(
                      'אין בלוקים בתבנית היומית.',
                      style: GoogleFonts.outfit(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  )
                else
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 340),
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: current.blocks.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (context, i) {
                        final b = current.blocks[i];
                        return Container(
                          decoration: BoxDecoration(
                            color: AppColors.surfaceVariant,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: ListTile(
                            title: Text(
                              b.title,
                              style: GoogleFonts.outfit(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: Text(
                              '${b.startTime} - ${b.endTime}',
                              style: GoogleFonts.outfit(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            trailing: IconButton(
                              icon: const Icon(Icons.delete_outline,
                                  color: AppColors.error),
                              onPressed: () => deleteBlock(b.id),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('סגור'),
                  ),
                ),
                const SizedBox(height: 8),
              ],
            ),
          );
        },
      ),
    );
  }

  List<RoutineBlock> _buildBaseWorkdayBlocks() {
    final templates = ref.read(templatesProvider);
    RoutineTemplate? base;

    for (final t in templates) {
      final normalized = t.title.replaceAll(' ', '');
      if (normalized.contains('ימיעבודה')) {
        base = t;
        break;
      }
    }

    if (base == null) {
      for (final t in templates) {
        if (base == null || t.blocks.length > base.blocks.length) {
          base = t;
        }
      }
    }

    if (base == null) return const <RoutineBlock>[];

    return base.blocks
        .map((b) => b.copyWith(id: _uuid.v4()))
        .toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    final habits = ref.watch(habitsProvider);
    final logsNotifier = ref.read(habitLogsProvider.notifier);
    final templatesNotifier = ref.read(templatesProvider.notifier);
    final weekCompletion =
        logsNotifier.weeklyCompletion(habits, _weekStart);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            // ── Week navigation header ───────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'תצוגת שבוע',
                          style: GoogleFonts.assistant(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        Text(
                          '${DateHelper.formatDate(_weekStart)} – ${DateHelper.formatDate(_weekStart.add(const Duration(days: 6)))}',
                          style: GoogleFonts.assistant(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: _prevWeek,
                    icon: const Icon(Icons.chevron_right),
                    color: AppColors.textSecondary,
                  ),
                  IconButton(
                    onPressed: _nextWeek,
                    icon: const Icon(Icons.chevron_left),
                    color: AppColors.textSecondary,
                  ),
                ],
              ),
            ),

            // ── Weekly progress bar ──────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'השלמת הרגלים השבוע',
                        style: GoogleFonts.assistant(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      Text(
                        '${(weekCompletion * 100).round()}%',
                        style: GoogleFonts.assistant(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: weekCompletion,
                      backgroundColor: AppColors.primaryLight,
                      valueColor: const AlwaysStoppedAnimation(AppColors.primary),
                      minHeight: 6,
                    ),
                  ),
                ],
              ),
            ),

            // ── Day cards ────────────────────────────────────────
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                itemCount: 7,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (ctx, i) {
                  final day = _weekStart.add(Duration(days: i));
                  final isToday = DateHelper.isToday(day);
                  final blocks = templatesNotifier.blocksForDay(day);
                  final dayHabits =
                      ref.read(habitsProvider.notifier).forDay(day);
                  final logsN = ref.read(habitLogsProvider.notifier);
                  final completedHabits =
                      dayHabits.where((h) => logsN.isCompleted(h.id, day)).length;
                  final tasksForDay =
                      ref.read(tasksProvider.notifier).forDate(day);

                  return _DayCard(
                    date: day,
                    isToday: isToday,
                    blockCount: blocks.length,
                    blockSummary: blocks
                        .take(3)
                        .map((b) => b.category.label)
                        .join(' · '),
                    habitsDone: completedHabits,
                    habitsTotal: dayHabits.length,
                    taskCount: tasksForDay.length,
                    onTap: () => _showDayDetail(context, day, blocks),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DayCard extends StatelessWidget {
  final DateTime date;
  final bool isToday;
  final int blockCount;
  final String blockSummary;
  final int habitsDone;
  final int habitsTotal;
  final int taskCount;
  final VoidCallback onTap;

  const _DayCard({
    required this.date,
    required this.isToday,
    required this.blockCount,
    required this.blockSummary,
    required this.habitsDone,
    required this.habitsTotal,
    required this.taskCount,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: isToday ? AppColors.primaryLight : AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isToday ? AppColors.primary.withOpacity(0.4) : AppColors.border,
          width: isToday ? 1.5 : 1,
        ),
      ),
      child: Row(
        children: [
          // Day label
          SizedBox(
            width: 48,
            child: Column(
              children: [
                Text(
                  DateHelper.shortDayName(date.weekday),
                  style: GoogleFonts.assistant(
                    fontSize: 12,
                    color: isToday ? AppColors.primary : AppColors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color:
                        isToday ? AppColors.primary : Colors.transparent,
                  ),
                  child: Center(
                    child: Text(
                      '${date.day}',
                      style: GoogleFonts.assistant(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: isToday
                            ? Colors.white
                            : AppColors.textPrimary,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          // Content
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (blockSummary.isNotEmpty)
                  Text(
                    blockSummary,
                    style: GoogleFonts.assistant(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  )
                else
                  Text(
                    'אין תבנית',
                    style: GoogleFonts.assistant(
                      fontSize: 13,
                      color: AppColors.textTertiary,
                    ),
                  ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    if (habitsTotal > 0) ...[
                      _Badge(
                        icon: Icons.repeat,
                        label: '$habitsDone/$habitsTotal הרגלים',
                        color: habitsDone == habitsTotal
                            ? AppColors.habit
                            : AppColors.textSecondary,
                      ),
                      const SizedBox(width: 8),
                    ],
                    if (taskCount > 0)
                      _Badge(
                        icon: Icons.check_box_outline_blank,
                        label: '$taskCount משימות',
                        color: AppColors.task,
                      ),
                  ],
                ),
              ],
            ),
          ),
          // Habit dots
          if (habitsTotal > 0)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: List.generate(
                habitsTotal.clamp(0, 5),
                (i) => Container(
                  width: 7,
                  height: 7,
                  margin: const EdgeInsets.only(right: 3),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: i < habitsDone
                        ? AppColors.habit
                        : AppColors.border,
                  ),
                ),
              ),
            ),
        ],
      ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _Badge(
      {required this.icon, required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 11, color: color),
        const SizedBox(width: 3),
        Text(
          label,
          style: GoogleFonts.assistant(
            fontSize: 11,
            color: color,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
