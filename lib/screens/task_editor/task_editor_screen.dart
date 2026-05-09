import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/date_helper.dart';
import '../../models/task.dart';
import '../../providers/schedule_provider.dart';
import '../../providers/tasks_provider.dart';

/// Full-featured task editor.
/// Pass [existingTask] to edit, or null to create.
/// Pass [initialDate] for the due date default.
class TaskEditorScreen extends ConsumerStatefulWidget {
  final Task? existingTask;
  final DateTime? initialDate;

  const TaskEditorScreen({
    super.key,
    this.existingTask,
    this.initialDate,
  });

  @override
  ConsumerState<TaskEditorScreen> createState() => _TaskEditorScreenState();
}

class _TaskEditorScreenState extends ConsumerState<TaskEditorScreen> {
  final _titleController = TextEditingController();
  final _notesController = TextEditingController();

  late DateTime _dueDate;
  late TaskPriority _priority;
  late TaskFlexibility _flexibility;
  late EnergyType _energyType;
  late int _estimatedMinutes;
  late bool _mustDoToday;
  late bool _canMove;
  late bool _canSplit;
  String? _preferredTimeStart;
  String? _preferredTimeEnd;

  bool get _isEdit => widget.existingTask != null;

  @override
  void initState() {
    super.initState();
    final t = widget.existingTask;
    _dueDate = t?.dueDate ?? widget.initialDate ?? DateTime.now();
    _priority = t?.priority ?? TaskPriority.medium;
    _flexibility = t?.flexibility ?? TaskFlexibility.soft;
    _energyType = t?.energyType ?? EnergyType.admin;
    _estimatedMinutes = t?.estimatedMinutes ?? 30;
    _mustDoToday = t?.mustDoToday ?? false;
    _canMove = t?.canMove ?? true;
    _canSplit = t?.canSplit ?? false;
    _preferredTimeStart = t?.preferredTimeStart;
    _preferredTimeEnd = t?.preferredTimeEnd;
    _titleController.text = t?.title ?? '';
    _notesController.text = t?.notes ?? '';
  }

  @override
  void dispose() {
    _titleController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final title = _titleController.text.trim();
    if (title.isEmpty) return;
    final scheduleNotifier = ref.read(scheduleProvider.notifier);

    if (_isEdit) {
      final originalDate = widget.existingTask!.dueDate;
      await ref.read(tasksProvider.notifier).update(
            widget.existingTask!.copyWith(
              title: title,
              dueDate: _dueDate,
              estimatedMinutes: _estimatedMinutes,
              priority: _priority,
              flexibility: _flexibility,
              mustDoToday: _mustDoToday,
              canMove: _canMove,
              canSplit: _canSplit,
              preferredTimeStart: _preferredTimeStart,
              preferredTimeEnd: _preferredTimeEnd,
              energyType: _energyType,
              notes: _notesController.text.trim().isEmpty
                  ? null
                  : _notesController.text.trim(),
            ),
          );
      if (originalDate != null &&
          !DateHelper.isSameDay(originalDate, _dueDate)) {
        scheduleNotifier.rebuild(originalDate);
      }
    } else {
      await ref.read(tasksProvider.notifier).add(
            title: title,
            dueDate: _dueDate,
            estimatedMinutes: _estimatedMinutes,
            priority: _priority,
            flexibility: _flexibility,
            mustDoToday: _mustDoToday,
            canMove: _canMove,
            canSplit: _canSplit,
            preferredTimeStart: _preferredTimeStart,
            preferredTimeEnd: _preferredTimeEnd,
            energyType: _energyType,
            notes: _notesController.text.trim().isEmpty
                ? null
                : _notesController.text.trim(),
          );
    }

    // Rebuild the day's schedule
    scheduleNotifier.rebuild(_dueDate);

    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          _isEdit ? 'עריכת משימה' : 'משימה חדשה',
          style: GoogleFonts.assistant(fontWeight: FontWeight.w700),
        ),
        actions: [
          TextButton(
            onPressed: _save,
            child: Text(
              'שמור',
              style: GoogleFonts.assistant(
                color: AppColors.primary,
                fontWeight: FontWeight.w700,
                fontSize: 16,
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // ── Title ──────────────────────────────────────────────
          TextField(
            controller: _titleController,
            autofocus: !_isEdit,
            textDirection: TextDirection.rtl,
            style: GoogleFonts.assistant(
                fontSize: 18, fontWeight: FontWeight.w600),
            decoration: const InputDecoration(
              hintText: 'מה צריך לעשות?',
              border: InputBorder.none,
              filled: false,
            ),
          ),
          const Divider(color: AppColors.border),
          const SizedBox(height: 16),

          // ── Due date ───────────────────────────────────────────
          _SectionLabel('תאריך יעד'),
          const SizedBox(height: 8),
          GestureDetector(
            onTap: _pickDate,
            child: _InfoRow(
              icon: Icons.calendar_today_outlined,
              label: DateHelper.formatDate(_dueDate),
            ),
          ),
          const SizedBox(height: 16),

          // ── Duration ───────────────────────────────────────────
          _SectionLabel('משך זמן'),
          const SizedBox(height: 8),
          _DurationPicker(
            value: _estimatedMinutes,
            onChanged: (v) => setState(() => _estimatedMinutes = v),
          ),
          const SizedBox(height: 16),

          // ── Priority ───────────────────────────────────────────
          _SectionLabel('עדיפות'),
          const SizedBox(height: 8),
          _SegmentedRow<TaskPriority>(
            values: TaskPriority.values,
            selected: _priority,
            label: (p) => p.label,
            color: (p) => _priorityColor(p),
            onSelect: (p) => setState(() => _priority = p),
          ),
          const SizedBox(height: 16),

          // ── Flexibility ────────────────────────────────────────
          _SectionLabel('גמישות'),
          const SizedBox(height: 8),
          _SegmentedRow<TaskFlexibility>(
            values: TaskFlexibility.values,
            selected: _flexibility,
            label: (f) => f.label,
            color: (_) => AppColors.routine,
            onSelect: (f) => setState(() => _flexibility = f),
          ),
          const SizedBox(height: 16),

          // ── Energy type ────────────────────────────────────────
          _SectionLabel('סוג אנרגיה'),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: EnergyType.values.map((e) {
              final sel = _energyType == e;
              return GestureDetector(
                onTap: () => setState(() => _energyType = e),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: sel ? AppColors.primary : AppColors.surfaceVariant,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    e.label,
                    style: GoogleFonts.assistant(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: sel ? Colors.white : AppColors.textSecondary,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),

          // ── Preferred time ─────────────────────────────────────
          _SectionLabel('שעה מועדפת (אופציונלי)'),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () => _pickTime(isStart: true),
                  child: _InfoRow(
                    icon: Icons.access_time,
                    label: _preferredTimeStart ?? 'מ-...',
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: GestureDetector(
                  onTap: () => _pickTime(isStart: false),
                  child: _InfoRow(
                    icon: Icons.access_time_filled,
                    label: _preferredTimeEnd ?? 'עד-...',
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // ── Toggles ────────────────────────────────────────────
          _SectionLabel('אפשרויות'),
          const SizedBox(height: 4),
          _ToggleRow(
            label: 'חייב היום',
            subtitle: 'לא ינידחה בשום מקרה',
            value: _mustDoToday,
            onChanged: (v) => setState(() => _mustDoToday = v),
          ),
          _ToggleRow(
            label: 'אפשר להזיז',
            subtitle: 'המנוע יכול לשבץ מחדש',
            value: _canMove,
            onChanged: (v) => setState(() => _canMove = v),
          ),
          _ToggleRow(
            label: 'אפשר לפצל',
            subtitle: 'חלק היום, חלק מחר',
            value: _canSplit,
            onChanged: (v) => setState(() => _canSplit = v),
          ),
          const SizedBox(height: 16),

          // ── Notes ──────────────────────────────────────────────
          _SectionLabel('הערות'),
          const SizedBox(height: 8),
          TextField(
            controller: _notesController,
            textDirection: TextDirection.rtl,
            maxLines: 3,
            decoration:
                const InputDecoration(hintText: 'הערות נוספות...'),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate,
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) setState(() => _dueDate = picked);
  }

  Future<void> _pickTime({required bool isStart}) async {
    final initial = TimeOfDay.now();
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked == null) return;
    final formatted =
        '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
    setState(() {
      if (isStart) {
        _preferredTimeStart = formatted;
      } else {
        _preferredTimeEnd = formatted;
      }
    });
  }

  Color _priorityColor(TaskPriority p) {
    switch (p) {
      case TaskPriority.low:
        return AppColors.textSecondary;
      case TaskPriority.medium:
        return AppColors.routine;
      case TaskPriority.high:
        return AppColors.error;
    }
  }
}

// ── Reusable sub-widgets ─────────────────────────────────────────────────────

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) => Text(
        text,
        style: GoogleFonts.assistant(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: AppColors.textSecondary,
          letterSpacing: 0.3,
        ),
      );
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  const _InfoRow({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.surfaceVariant,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(icon, size: 16, color: AppColors.textSecondary),
            const SizedBox(width: 8),
            Text(
              label,
              style: GoogleFonts.assistant(
                fontSize: 14,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
      );
}

class _DurationPicker extends StatelessWidget {
  final int value;
  final ValueChanged<int> onChanged;
  const _DurationPicker({required this.value, required this.onChanged});

  String _label(int m) {
    if (m < 60) return '$m דקות';
    final h = m ~/ 60;
    final min = m % 60;
    return min == 0 ? '$h שעות' : '$h שע׳ $min דקות';
  }

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Expanded(
            child: Slider(
              value: value.toDouble(),
              min: 10,
              max: 240,
              divisions: 23,
              activeColor: AppColors.primary,
              onChanged: (v) => onChanged(v.round()),
            ),
          ),
          Container(
            width: 80,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              _label(value),
              style: GoogleFonts.assistant(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
          ),
        ],
      );
}

class _SegmentedRow<T> extends StatelessWidget {
  final List<T> values;
  final T selected;
  final String Function(T) label;
  final Color Function(T) color;
  final ValueChanged<T> onSelect;

  const _SegmentedRow({
    required this.values,
    required this.selected,
    required this.label,
    required this.color,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) => Row(
        children: values
            .map((v) => Expanded(
                  child: GestureDetector(
                    onTap: () => onSelect(v),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: selected == v
                            ? color(v)
                            : AppColors.surfaceVariant,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Center(
                        child: Text(
                          label(v),
                          style: GoogleFonts.assistant(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: selected == v
                                ? Colors.white
                                : AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  ),
                ))
            .toList(),
      );
}

class _ToggleRow extends StatelessWidget {
  final String label;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _ToggleRow({
    required this.label,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) => SwitchListTile.adaptive(
        title: Text(label, style: GoogleFonts.assistant(fontSize: 15)),
        subtitle: Text(subtitle,
            style: GoogleFonts.assistant(
                fontSize: 12, color: AppColors.textSecondary)),
        value: value,
        onChanged: onChanged,
        activeColor: AppColors.primary,
        contentPadding: EdgeInsets.zero,
      );
}
