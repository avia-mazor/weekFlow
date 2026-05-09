import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/date_helper.dart';
import '../../models/day_state.dart';
import '../../models/schedule_change.dart';
import '../../models/scheduled_item.dart';
import '../../providers/day_state_provider.dart';
import '../../providers/habit_logs_provider.dart';
import '../../providers/habits_provider.dart';
import '../../providers/schedule_provider.dart';
import '../../widgets/progress_ring.dart';

class TodayScreen extends ConsumerStatefulWidget {
  const TodayScreen({super.key});

  @override
  ConsumerState<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends ConsumerState<TodayScreen> {
  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final schedule = ref.watch(dayScheduleProvider(today));
    final dayState = ref.watch(todayStateProvider);
    final habits = ref.watch(habitsProvider);
    final logsNotifier = ref.read(habitLogsProvider.notifier);
    final scheduleNotifier = ref.read(scheduleProvider.notifier);

    final completion = logsNotifier.todayCompletion(habits);
    final overload = scheduleNotifier.overloadScore(today);

    final displayItems = schedule
        .where((i) =>
            i.status == ScheduledStatus.scheduled ||
            i.status == ScheduledStatus.completed)
        .toList()
      ..sort((a, b) => a.startTime.compareTo(b.startTime));

    final completedCount =
        schedule.where((i) => i.status == ScheduledStatus.completed).length;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _greeting(),
                            style: GoogleFonts.outfit(
                              fontSize: 14,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            DateHelper.formatDateFull(today),
                            style: GoogleFonts.outfit(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    ProgressRing(
                      progress: completion,
                      size: 56,
                      strokeWidth: 6,
                      color: AppColors.primary,
                      child: Text(
                        '${(completion * 100).round()}%',
                        style: GoogleFonts.outfit(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                child: Row(
                  children: [
                    _EnergyPicker(dayState: dayState, date: today),
                    const Spacer(),
                    if (overload > 0.75)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.error.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.warning_amber_rounded,
                                size: 13, color: AppColors.error),
                            const SizedBox(width: 4),
                            Text(
                              'יום עמוס',
                              style: GoogleFonts.outfit(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.error,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 4),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _ActionChip(
                        label: 'הצל את היום',
                        icon: Icons.auto_fix_high,
                        color: AppColors.primary,
                        onTap: () => _onSaveMyDay(context, today),
                      ),
                      const SizedBox(width: 8),
                      _ActionChip(
                        label: 'איזון מחדש',
                        icon: Icons.balance,
                        color: AppColors.routine,
                        onTap: () => _onRebalance(context, today),
                      ),
                      const SizedBox(width: 8),
                      _ActionChip(
                        label: 'חד-פעמי',
                        icon: Icons.flash_on_outlined,
                        color: AppColors.primary,
                        onTap: () => _showQuickOneTimeDialog(context, today),
                      ),
                      const SizedBox(width: 8),
                      _ActionChip(
                        label: 'הוסף אירוע',
                        icon: Icons.event,
                        color: AppColors.task,
                        onTap: () =>
                            context.push('/add-event?date=${today.toIso8601String()}'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(child: _HabitsRow(date: today)),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 6),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'לוח הזמנים',
                      style: GoogleFonts.outfit(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    Text(
                      '$completedCount / ${schedule.length} בוצעו',
                      style: GoogleFonts.outfit(
                        fontSize: 12,
                        color: AppColors.textTertiary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (displayItems.isNotEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: ReorderableListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    buildDefaultDragHandles: false,
                    itemCount: displayItems.length,
                    onReorder: (oldIndex, newIndex) => _onTimelineReorder(
                      context: context,
                      date: today,
                      items: displayItems,
                      oldIndex: oldIndex,
                      newIndex: newIndex,
                    ),
                    itemBuilder: (ctx, i) {
                      final item = displayItems[i];
                      return Padding(
                        key: ValueKey('timeline_${item.id}'),
                        padding: const EdgeInsets.only(bottom: 8),
                        child: _ScheduledItemCard(
                          item: item,
                          date: today,
                          dragHandle: ReorderableDragStartListener(
                            index: i,
                            child: Icon(
                              Icons.drag_indicator_rounded,
                              size: 18,
                              color: item.isLocked
                                  ? AppColors.textTertiary
                                  : AppColors.textSecondary,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              )
            else
              SliverFillRemaining(
                child: Center(
                  child: Text(
                    'היום ריק',
                    style: GoogleFonts.outfit(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ),
            const SliverToBoxAdapter(child: SizedBox(height: 80)),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/add-task?date=${today.toIso8601String()}'),
        label: Text('משימה', style: GoogleFonts.outfit(fontWeight: FontWeight.w700)),
        icon: const Icon(Icons.add),
      ),
    );
  }

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'בוקר טוב';
    if (h < 17) return 'צהריים טובים';
    if (h < 21) return 'ערב טוב';
    return 'לילה טוב';
  }

  void _onSaveMyDay(BuildContext context, DateTime date) {
    final result = ref.read(scheduleProvider.notifier).saveMyDay(date);
    _showResultSnackbar(context, result);
  }

  void _onRebalance(BuildContext context, DateTime date) {
    final result = ref.read(scheduleProvider.notifier).rebalanceDay(date);
    _showResultSnackbar(context, result);
  }

  void _showResultSnackbar(BuildContext context, RebalanceResult result) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(result.summary, style: GoogleFonts.outfit()),
        backgroundColor: AppColors.primary,
      ),
    );
  }

  void _onTimelineReorder({
    required BuildContext context,
    required DateTime date,
    required List<ScheduledItem> items,
    required int oldIndex,
    required int newIndex,
  }) {
    if (newIndex > oldIndex) newIndex--;
    if (oldIndex == newIndex) return;
    final moving = items[oldIndex];

    if (moving.status == ScheduledStatus.completed) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('לא ניתן להזיז פריט שהושלם')),
      );
      return;
    }

    final reordered = List<ScheduledItem>.from(items)
      ..removeAt(oldIndex)
      ..insert(newIndex, moving);
    final targetStart = newIndex == 0
        ? reordered.first.startTime
        : reordered[newIndex - 1].endTime;

    final result = ref.read(scheduleProvider.notifier).moveItemToTime(
          itemId: moving.id,
          date: date,
          newStartTime: targetStart,
        );
    final msg = result.explanations.isNotEmpty
        ? result.explanations.first
        : 'הלו"ז עודכן';
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg, style: GoogleFonts.outfit())),
    );
  }

  Future<void> _showQuickOneTimeDialog(BuildContext context, DateTime date) async {
    final titleController = TextEditingController();
    var selectedTime = TimeOfDay.now();
    var duration = 45;

    final submitted = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocalState) => AlertDialog(
          title: Text('פריט חד-פעמי',
              style: GoogleFonts.outfit(fontWeight: FontWeight.w700)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleController,
                decoration: const InputDecoration(hintText: 'שם הפגישה/אירוע'),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () async {
                    final picked = await showTimePicker(
                      context: ctx,
                      initialTime: selectedTime,
                    );
                    if (picked != null) {
                      setLocalState(() => selectedTime = picked);
                    }
                  },
                  icon: const Icon(Icons.access_time),
                  label: Text(
                    '${selectedTime.hour.toString().padLeft(2, '0')}:${selectedTime.minute.toString().padLeft(2, '0')}',
                  ),
                ),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<int>(
                initialValue: duration,
                items: const [15, 30, 45, 60, 90, 120]
                    .map((m) => DropdownMenuItem<int>(
                          value: m,
                          child: Text('$m דק׳'),
                        ))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setLocalState(() => duration = v);
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('ביטול'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('הוסף'),
            ),
          ],
        ),
      ),
    );

    if (submitted != true) return;
    final title = titleController.text.trim();
    if (title.isEmpty) return;

    final startTime =
        '${selectedTime.hour.toString().padLeft(2, '0')}:${selectedTime.minute.toString().padLeft(2, '0')}';

    final result = await ref
        .read(scheduleProvider.notifier)
        .addOneTimeEventAndRebalance(
          date: date,
          title: title,
          startTime: startTime,
          durationMinutes: duration,
        );

    if (!mounted) return;
    _showResultSnackbar(context, result);
  }
}

class _EnergyPicker extends ConsumerWidget {
  final DayState dayState;
  final DateTime date;

  const _EnergyPicker({required this.dayState, required this.date});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Row(
      children: EnergyLevel.values.map((level) {
        final selected = dayState.energyLevel == level;
        return GestureDetector(
          onTap: () => ref.read(dayStateProvider.notifier).setEnergy(date, level),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            margin: const EdgeInsets.only(left: 6),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: selected ? _levelColor(level) : AppColors.surfaceVariant,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              _levelLabel(level),
              style: GoogleFonts.outfit(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: selected ? Colors.white : AppColors.textSecondary,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Color _levelColor(EnergyLevel l) {
    switch (l) {
      case EnergyLevel.low:
        return AppColors.textSecondary;
      case EnergyLevel.medium:
        return AppColors.routine;
      case EnergyLevel.high:
        return AppColors.habit;
    }
  }

  String _levelLabel(EnergyLevel l) {
    switch (l) {
      case EnergyLevel.low:
        return 'נמוכה';
      case EnergyLevel.medium:
        return 'בינונית';
      case EnergyLevel.high:
        return 'גבוהה';
    }
  }
}

class _ActionChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _ActionChip({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 6),
            Text(
              label,
              style: GoogleFonts.outfit(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HabitsRow extends ConsumerWidget {
  final DateTime date;

  const _HabitsRow({required this.date});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final habitsNotifier = ref.read(habitsProvider.notifier);
    final logsNotifier = ref.read(habitLogsProvider.notifier);
    ref.watch(habitLogsProvider);

    final habits = habitsNotifier.forDay(date);
    if (habits.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 6),
          child: Text(
            'הרגלים להיום',
            style: GoogleFonts.outfit(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
        ),
        SizedBox(
          height: 44,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            scrollDirection: Axis.horizontal,
            itemCount: habits.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (ctx, i) {
              final habit = habits[i];
              final done = logsNotifier.isCompleted(habit.id, date);
              return GestureDetector(
                onTap: () => logsNotifier.toggle(habit.id, date),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: done ? habit.category.color : habit.category.bgColor,
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        done ? Icons.check_circle : Icons.circle_outlined,
                        size: 14,
                        color: done ? Colors.white : habit.category.color,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        habit.title,
                        style: GoogleFonts.outfit(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: done ? Colors.white : habit.category.color,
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
    );
  }
}

class _ScheduledItemCard extends ConsumerWidget {
  final ScheduledItem item;
  final DateTime date;
  final Widget? dragHandle;

  const _ScheduledItemCard({
    required this.item,
    required this.date,
    this.dragHandle,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDone = item.status == ScheduledStatus.completed;
    final color = item.blockCategory?.color ?? AppColors.primary;

    return Dismissible(
      key: ValueKey(item.id),
      background: _slideBackground(Icons.check, AppColors.success, Alignment.centerRight),
      secondaryBackground:
          _slideBackground(Icons.arrow_forward, AppColors.warning, Alignment.centerLeft),
      confirmDismiss: (dir) async {
        if (dir == DismissDirection.startToEnd) {
          ref.read(scheduleProvider.notifier).completeItem(item.id, date);
        } else {
          ref.read(scheduleProvider.notifier).moveItemToTomorrow(item.id, date);
        }
        return false;
      },
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          boxShadow: const [AppColors.cardShadowSm],
        ),
        child: ListTile(
          title: Text(
            item.title,
            style: GoogleFonts.outfit(
              fontWeight: FontWeight.w600,
              decoration: isDone ? TextDecoration.lineThrough : null,
            ),
          ),
          subtitle: Text('${item.startTime} - ${item.endTime} • ${item.durationMinutes} דק׳'),
          leading: CircleAvatar(
            radius: 10,
            backgroundColor: color,
          ),
          trailing: dragHandle,
          onLongPress: () => _showActions(context, ref),
        ),
      ),
    );
  }

  Widget _slideBackground(IconData icon, Color color, Alignment align) {
    return Container(
      alignment: align,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Icon(icon, color: color),
    );
  }

  void _showActions(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.check_circle_outline),
            title: const Text('סמן כבוצע'),
            onTap: () {
              Navigator.pop(ctx);
              ref.read(scheduleProvider.notifier).completeItem(item.id, date);
            },
          ),
          ListTile(
            leading: const Icon(Icons.arrow_forward),
            title: const Text('העבר למחר'),
            onTap: () {
              Navigator.pop(ctx);
              ref.read(scheduleProvider.notifier).moveItemToTomorrow(item.id, date);
            },
          ),
        ],
      ),
    );
  }
}
