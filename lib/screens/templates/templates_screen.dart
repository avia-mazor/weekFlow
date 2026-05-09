import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:uuid/uuid.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/date_helper.dart';
import '../../models/routine_block.dart';
import '../../models/routine_template.dart';
import '../../providers/schedule_provider.dart';
import '../../providers/templates_provider.dart';

class TemplatesScreen extends ConsumerWidget {
  const TemplatesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final templates = ref.watch(templatesProvider);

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
                      'תבניות שבועיות',
                      style: GoogleFonts.outfit(
                        fontSize: 26,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'הלוז הקבוע שלך לכל יום בשבוע',
                      style: GoogleFonts.outfit(
                        fontSize: 14,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // Weekly timetable preview
            if (templates.isNotEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                  child: _WeeklyPreview(templates: templates),
                ),
              ),
            if (templates.isEmpty)
              SliverFillRemaining(
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.view_list_outlined,
                          size: 56, color: AppColors.textTertiary),
                      const SizedBox(height: 12),
                      Text(
                        'אין תבניות',
                        style: GoogleFonts.outfit(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else
              SliverList(
                delegate: SliverChildBuilderDelegate(
                  (ctx, i) {
                    final template = templates[i];
                    return Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                      child: _TemplateCard(
                        template: template,
                        onDelete: template.isDefault
                            ? null
                            : () async {
                                await ref
                                    .read(templatesProvider.notifier)
                                    .delete(template.id);
                                ref
                                    .read(scheduleProvider.notifier)
                                    .invalidateAll();
                              },
                        onEdit: () =>
                            _showEditTemplate(context, ref, template),
                      ),
                    );
                  },
                  childCount: templates.length,
                ),
              ),
            const SliverToBoxAdapter(child: SizedBox(height: 24)),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddTemplate(context, ref),
        child: const Icon(Icons.add),
      ),
    );
  }

  void _showAddTemplate(BuildContext context, WidgetRef ref) {
    final titleController = TextEditingController();
    final selectedDays = <int>{};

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
        child: StatefulBuilder(
          builder: (ctx, setState) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'תבנית חדשה',
                style: GoogleFonts.outfit(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: titleController,
                autofocus: true,
                decoration: const InputDecoration(hintText: 'שם התבנית'),
                textDirection: TextDirection.rtl,
              ),
              const SizedBox(height: 14),
              Text(
                'ימים',
                style: GoogleFonts.outfit(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              // Jewish/Israeli day order: Sun(0) ... Sat(6)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [0, 1, 2, 3, 4, 5, 6].map<Widget>((dayIndex) {
                  final selected = selectedDays.contains(dayIndex);
                  return GestureDetector(
                    onTap: () => setState(() {
                      if (selected) {
                        selectedDays.remove(dayIndex);
                      } else {
                        selectedDays.add(dayIndex);
                      }
                    }),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: selected
                            ? AppColors.primary
                            : AppColors.surfaceVariant,
                      ),
                      child: Center(
                        child: Text(
                          DateHelper.zeroBasedToShortName(dayIndex)
                              .characters
                              .first,
                          style: GoogleFonts.outfit(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: selected
                                ? Colors.white
                                : AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () async {
                    final title = titleController.text.trim();
                    if (title.isEmpty || selectedDays.isEmpty) return;
                    await ref.read(templatesProvider.notifier).add(
                          RoutineTemplate(
                            id: const Uuid().v4(),
                            title: title,
                            applicableDays:
                                selectedDays.toList()..sort(),
                            blocks: [],
                          ),
                        );
                    ref.read(scheduleProvider.notifier).invalidateAll();
                    Navigator.pop(ctx);
                  },
                  child: const Text('צור תבנית'),
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  void _showEditTemplate(
      BuildContext context, WidgetRef ref, RoutineTemplate template) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _TemplateEditScreen(template: template, ref: ref),
      ),
    );
  }
}

// ── Weekly timetable preview ──────────────────────────────────────────────────

class _WeeklyPreview extends StatelessWidget {
  final List<RoutineTemplate> templates;

  const _WeeklyPreview({required this.templates});

  List<RoutineBlock> _blocksForDay(int day) {
    final blocks = <RoutineBlock>[];
    for (final t in templates) {
      if (t.applicableDays.contains(day)) blocks.addAll(t.blocks);
    }
    blocks.sort((a, b) => a.startTime.compareTo(b.startTime));
    return blocks;
  }

  @override
  Widget build(BuildContext context) {
    // Jewish/Israeli week: Sun(0) ... Sat(6)
    const israeliOrder = [0, 1, 2, 3, 4, 5, 6];
    const dayLabels = ['א׳', 'ב׳', 'ג׳', 'ד׳', 'ה׳', 'ו׳', 'ש׳'];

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
            children: [
              const Icon(Icons.calendar_view_week_outlined,
                  size: 16, color: AppColors.primary),
              const SizedBox(width: 6),
              Text(
                'לוז שבועי',
                style: GoogleFonts.outfit(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: List.generate(7, (i) {
              final day = israeliOrder[i];
              final blocks = _blocksForDay(day);
              return Expanded(
                child: Column(
                  children: [
                    Text(
                      dayLabels[i],
                      style: GoogleFonts.outfit(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textTertiary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    if (blocks.isEmpty)
                      Container(
                        height: 80,
                        margin: const EdgeInsets.symmetric(horizontal: 1),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceVariant,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      )
                    else
                      _DayColumn(blocks: blocks),
                  ],
                ),
              );
            }),
          ),
          const SizedBox(height: 12),
          // Legend
          Wrap(
            spacing: 10,
            runSpacing: 6,
            children: BlockCategory.values.where((c) {
              return templates.any((t) => t.blocks.any((b) => b.category == c));
            }).map((c) {
              return Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: c.color,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    c.label,
                    style: GoogleFonts.outfit(
                      fontSize: 10,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class _DayColumn extends StatelessWidget {
  final List<RoutineBlock> blocks;

  const _DayColumn({required this.blocks});

  int _toMinutes(String t) {
    final p = t.split(':');
    return int.parse(p[0]) * 60 + int.parse(p[1]);
  }

  @override
  Widget build(BuildContext context) {
    // Show day from 6:00 to 24:00 = 1080 minutes window
    const startMin = 6 * 60;
    const endMin = 24 * 60;
    const totalMin = endMin - startMin;
    const columnHeight = 80.0;

    return SizedBox(
      height: columnHeight,
      child: Stack(
        children: [
          // Background
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 1),
            decoration: BoxDecoration(
              color: AppColors.surfaceVariant,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          ...blocks.map((b) {
            final blockStart =
                (_toMinutes(b.startTime) - startMin).clamp(0, totalMin);
            final blockEnd =
                (_toMinutes(b.startTime) + b.durationMinutes - startMin)
                    .clamp(0, totalMin);
            final top = blockStart / totalMin * columnHeight;
            final height = ((blockEnd - blockStart) / totalMin * columnHeight)
                .clamp(2.0, columnHeight);
            return Positioned(
              top: top,
              left: 1,
              right: 1,
              height: height,
              child: Container(
                decoration: BoxDecoration(
                  color: b.category.color.withValues(alpha: 0.85),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}

// ── Template card ─────────────────────────────────────────────────────────────

class _TemplateCard extends StatelessWidget {
  final RoutineTemplate template;
  final VoidCallback? onDelete;
  final VoidCallback onEdit;

  const _TemplateCard({
    required this.template,
    required this.onDelete,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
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
            children: [
              Expanded(
                child: Text(
                  template.title,
                  style: GoogleFonts.outfit(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              if (template.isDefault)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'ברירת מחדל',
                    style: GoogleFonts.outfit(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              IconButton(
                onPressed: onEdit,
                icon: const Icon(Icons.edit_outlined,
                    size: 18, color: AppColors.textSecondary),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
              if (onDelete != null) ...[
                const SizedBox(width: 8),
                IconButton(
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete_outline,
                      size: 18, color: AppColors.error),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
          // Applicable days
          Wrap(
            spacing: 4,
            children: template.applicableDays.map((d) {
              return Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.surfaceVariant,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  DateHelper.zeroBasedToShortName(d),
                  style: GoogleFonts.outfit(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
              );
            }).toList(),
          ),
          if (template.blocks.isNotEmpty) ...[
            const SizedBox(height: 10),
            const Divider(color: AppColors.border, height: 1),
            const SizedBox(height: 10),
            ...template.blocks.take(4).map((b) => Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: b.category.color,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        b.startTime,
                        style: GoogleFonts.outfit(
                          fontSize: 12,
                          color: AppColors.textTertiary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          b.notes != null
                              ? '${b.title}  ·  ${b.notes}'
                              : b.title,
                          style: GoogleFonts.outfit(
                            fontSize: 13,
                            color: AppColors.textPrimary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                )),
            if (template.blocks.length > 4)
              Text(
                '+ ${template.blocks.length - 4} בלוקים נוספים',
                style: GoogleFonts.outfit(
                  fontSize: 12,
                  color: AppColors.textTertiary,
                ),
              ),
          ],
        ],
      ),
    );
  }
}

// ── Template edit screen ──────────────────────────────────────────────────────

class _TemplateEditScreen extends StatefulWidget {
  final RoutineTemplate template;
  final WidgetRef ref;

  const _TemplateEditScreen({required this.template, required this.ref});

  @override
  State<_TemplateEditScreen> createState() => _TemplateEditScreenState();
}

class _TemplateEditScreenState extends State<_TemplateEditScreen> {
  late RoutineTemplate _template;

  @override
  void initState() {
    super.initState();
    _template = widget.template;
  }

  Future<void> _save() async {
    await widget.ref.read(templatesProvider.notifier).update(_template);
    widget.ref.read(scheduleProvider.notifier).invalidateAll();
    Navigator.pop(context);
  }

  void _editBlock(RoutineBlock block, int index) {
    final titleController = TextEditingController(text: block.title);
    final notesController = TextEditingController(text: block.notes ?? '');
    BlockCategory category = block.category;
    String startTime = block.startTime;
    int duration = block.durationMinutes;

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
        child: StatefulBuilder(
          builder: (ctx, setS) => SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'ערוך בלוק',
                        style: GoogleFonts.outfit(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    // Delete from edit sheet
                    IconButton(
                      onPressed: () {
                        Navigator.pop(ctx);
                        setState(() {
                          final blocks = List.of(_template.blocks)
                            ..removeAt(index);
                          _template = _template.copyWith(blocks: blocks);
                        });
                      },
                      icon: const Icon(Icons.delete_outline,
                          color: AppColors.error),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: titleController,
                  autofocus: true,
                  decoration: const InputDecoration(hintText: 'שם הבלוק'),
                  textDirection: TextDirection.rtl,
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: notesController,
                  decoration: const InputDecoration(
                    hintText: 'פירוט / פרויקט (אופציונלי)',
                  ),
                  textDirection: TextDirection.rtl,
                ),
                const SizedBox(height: 12),
                Text(
                  'סוג',
                  style: GoogleFonts.outfit(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 36,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: BlockCategory.values.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (_, i) {
                      final c = BlockCategory.values[i];
                      final sel = category == c;
                      return GestureDetector(
                        onTap: () => setS(() => category = c),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: sel ? c.color : c.bgColor,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            c.label,
                            style: GoogleFonts.outfit(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: sel ? Colors.white : c.color,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () async {
                          final parts = startTime.split(':');
                          final picked = await showTimePicker(
                            context: ctx,
                            initialTime: TimeOfDay(
                              hour: int.parse(parts[0]),
                              minute: int.parse(parts[1]),
                            ),
                          );
                          if (picked != null) {
                            setS(() => startTime =
                                '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}');
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 12),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceVariant,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.access_time,
                                  size: 16, color: AppColors.textSecondary),
                              const SizedBox(width: 8),
                              Text(
                                startTime,
                                style: GoogleFonts.outfit(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceVariant,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.timer_outlined,
                                size: 16, color: AppColors.textSecondary),
                            Expanded(
                              child: Slider(
                                value: duration.toDouble(),
                                min: 15,
                                max: 480,
                                divisions: 31,
                                activeColor: AppColors.primary,
                                onChanged: (v) =>
                                    setS(() => duration = v.round()),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                Text(
                  'משך: ${_formatDuration(duration)}',
                  style: GoogleFonts.outfit(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      final title = titleController.text.trim();
                      if (title.isEmpty) return;
                      final notes = notesController.text.trim();
                      final updated = block.copyWith(
                        title: title,
                        notes: notes.isEmpty ? null : notes,
                        category: category,
                        startTime: startTime,
                        durationMinutes: duration,
                      );
                      setState(() {
                        final blocks = List.of(_template.blocks);
                        blocks[index] = updated;
                        blocks.sort(
                            (a, b) => a.startTime.compareTo(b.startTime));
                        _template = _template.copyWith(blocks: blocks);
                      });
                      Navigator.pop(ctx);
                    },
                    child: const Text('שמור שינויים'),
                  ),
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _addBlock() {
    final titleController = TextEditingController();
    final notesController = TextEditingController();
    BlockCategory category = BlockCategory.work;
    String startTime = '09:00';
    int duration = 60;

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
        child: StatefulBuilder(
          builder: (ctx, setS) => SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'בלוק חדש',
                  style: GoogleFonts.outfit(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: titleController,
                  autofocus: true,
                  decoration: const InputDecoration(hintText: 'שם הבלוק'),
                  textDirection: TextDirection.rtl,
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: notesController,
                  decoration: const InputDecoration(
                    hintText: 'פירוט / פרויקט (אופציונלי)',
                  ),
                  textDirection: TextDirection.rtl,
                ),
                const SizedBox(height: 12),
                // Category selector
                Text(
                  'סוג',
                  style: GoogleFonts.outfit(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 36,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: BlockCategory.values.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (_, i) {
                      final c = BlockCategory.values[i];
                      final sel = category == c;
                      return GestureDetector(
                        onTap: () => setS(() => category = c),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: sel ? c.color : c.bgColor,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            c.label,
                            style: GoogleFonts.outfit(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: sel ? Colors.white : c.color,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 12),
                // Time + Duration row
                Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () async {
                          final picked = await showTimePicker(
                            context: ctx,
                            initialTime: const TimeOfDay(hour: 9, minute: 0),
                          );
                          if (picked != null) {
                            setS(() => startTime =
                                '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}');
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 12),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceVariant,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.access_time,
                                  size: 16, color: AppColors.textSecondary),
                              const SizedBox(width: 8),
                              Text(
                                startTime,
                                style: GoogleFonts.outfit(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceVariant,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.timer_outlined,
                                size: 16, color: AppColors.textSecondary),
                            Expanded(
                              child: Slider(
                                value: duration.toDouble(),
                                min: 15,
                                max: 480,
                                divisions: 31,
                                activeColor: AppColors.primary,
                                onChanged: (v) =>
                                    setS(() => duration = v.round()),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                Text(
                  'משך: ${_formatDuration(duration)}',
                  style: GoogleFonts.outfit(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      final title = titleController.text.trim();
                      if (title.isEmpty) return;
                      final notes = notesController.text.trim();
                      final block = RoutineBlock(
                        id: const Uuid().v4(),
                        title: title,
                        notes: notes.isEmpty ? null : notes,
                        category: category,
                        startTime: startTime,
                        durationMinutes: duration,
                      );
                      setState(() {
                        _template = _template.copyWith(
                          blocks: [..._template.blocks, block]
                            ..sort((a, b) =>
                                a.startTime.compareTo(b.startTime)),
                        );
                      });
                      Navigator.pop(ctx);
                    },
                    child: const Text('הוסף בלוק'),
                  ),
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _formatDuration(int minutes) {
    if (minutes < 60) return '$minutes דקות';
    final h = minutes ~/ 60;
    final m = minutes % 60;
    return m == 0 ? '$h שעות' : '$h שעות $m דקות';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          _template.title,
          style: GoogleFonts.outfit(fontWeight: FontWeight.w700),
        ),
        actions: [
          TextButton(
            onPressed: _save,
            child: Text(
              'שמור',
              style: GoogleFonts.outfit(
                color: AppColors.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
      body: _template.blocks.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.add_circle_outline,
                      size: 56, color: AppColors.textTertiary),
                  const SizedBox(height: 12),
                  Text(
                    'הוסיפי בלוקים לתבנית',
                    style: GoogleFonts.outfit(
                      fontSize: 16,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(20),
              itemCount: _template.blocks.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (ctx, i) {
                final block = _template.blocks[i];
                return Dismissible(
                  key: ValueKey(block.id),
                  direction: DismissDirection.endToStart,
                  background: Container(
                    alignment: Alignment.centerLeft,
                    padding: const EdgeInsets.only(left: 16),
                    decoration: BoxDecoration(
                      color: AppColors.error.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(Icons.delete_outline,
                        color: AppColors.error),
                  ),
                  onDismissed: (_) {
                    setState(() {
                      final blocks = List.of(_template.blocks)..removeAt(i);
                      _template = _template.copyWith(blocks: blocks);
                    });
                  },
                  child: GestureDetector(
                    onTap: () => _editBlock(block, i),
                    child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      color: block.category.bgColor,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                          color: block.category.color.withValues(alpha: 0.3)),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 4,
                          height: 40,
                          decoration: BoxDecoration(
                            color: block.category.color,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                block.title,
                                style: GoogleFonts.outfit(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              if (block.notes != null) ...[
                                const SizedBox(height: 2),
                                Text(
                                  block.notes!,
                                  style: GoogleFonts.outfit(
                                    fontSize: 12,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 2),
                              Text(
                                '${block.timeRange}  ·  ${_formatDuration(block.durationMinutes)}',
                                style: GoogleFonts.outfit(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: block.category.color.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            block.category.label,
                            style: GoogleFonts.outfit(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: block.category.color,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: _addBlock,
        child: const Icon(Icons.add),
      ),
    );
  }
}
