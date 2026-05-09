import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/date_helper.dart';
import '../../models/fixed_event.dart';
import '../../providers/events_provider.dart';
import '../../providers/schedule_provider.dart';

class EventEditorScreen extends ConsumerStatefulWidget {
  final FixedEvent? existingEvent;
  final DateTime? initialDate;

  const EventEditorScreen({
    super.key,
    this.existingEvent,
    this.initialDate,
  });

  @override
  ConsumerState<EventEditorScreen> createState() => _EventEditorScreenState();
}

class _EventEditorScreenState extends ConsumerState<EventEditorScreen> {
  final _titleController = TextEditingController();
  final _locationController = TextEditingController();
  final _notesController = TextEditingController();

  late DateTime _date;
  late String _startTime;
  late String _endTime;

  bool get _isEdit => widget.existingEvent != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existingEvent;
    _date = e?.date ?? widget.initialDate ?? DateTime.now();
    _startTime = e?.startTime ?? '10:00';
    _endTime = e?.endTime ?? '11:00';
    _titleController.text = e?.title ?? '';
    _locationController.text = e?.location ?? '';
    _notesController.text = e?.notes ?? '';
  }

  @override
  void dispose() {
    _titleController.dispose();
    _locationController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final title = _titleController.text.trim();
    if (title.isEmpty) return;
    final scheduleNotifier = ref.read(scheduleProvider.notifier);

    if (_isEdit) {
      final originalDate = widget.existingEvent!.date;
      await ref.read(eventsProvider.notifier).update(
            widget.existingEvent!.copyWith(
              title: title,
              date: _date,
              startTime: _startTime,
              endTime: _endTime,
              location: _locationController.text.trim().isEmpty
                  ? null
                  : _locationController.text.trim(),
              notes: _notesController.text.trim().isEmpty
                  ? null
                  : _notesController.text.trim(),
            ),
          );
      if (!DateHelper.isSameDay(originalDate, _date)) {
        scheduleNotifier.rebuild(originalDate);
      }
    } else {
      await ref.read(eventsProvider.notifier).add(
            title: title,
            date: _date,
            startTime: _startTime,
            endTime: _endTime,
            location: _locationController.text.trim().isEmpty
                ? null
                : _locationController.text.trim(),
            notes: _notesController.text.trim().isEmpty
                ? null
                : _notesController.text.trim(),
          );
    }

    scheduleNotifier.rebuild(_date);
    if (mounted) Navigator.pop(context);
  }

  Future<void> _pickTime({required bool isStart}) async {
    final current = isStart ? _startTime : _endTime;
    final parts = current.split(':');
    final initial =
        TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1]));
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked == null) return;
    final fmt =
        '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
    setState(() {
      if (isStart) {
        _startTime = fmt;
      } else {
        _endTime = fmt;
      }
    });
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) setState(() => _date = picked);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          _isEdit ? 'עריכת אירוע' : 'אירוע חדש',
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
          TextField(
            controller: _titleController,
            autofocus: !_isEdit,
            textDirection: TextDirection.rtl,
            style: GoogleFonts.assistant(
                fontSize: 18, fontWeight: FontWeight.w600),
            decoration: const InputDecoration(
              hintText: 'שם האירוע',
              border: InputBorder.none,
              filled: false,
            ),
          ),
          const Divider(color: AppColors.border),
          const SizedBox(height: 16),

          // Date
          _Label('תאריך'),
          const SizedBox(height: 8),
          GestureDetector(
            onTap: _pickDate,
            child: _Row(
                icon: Icons.calendar_today_outlined,
                label: DateHelper.formatDate(_date)),
          ),
          const SizedBox(height: 16),

          // Time
          _Label('שעה'),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () => _pickTime(isStart: true),
                  child: _Row(icon: Icons.access_time, label: _startTime),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Text('–',
                    style: GoogleFonts.assistant(
                        fontSize: 16, color: AppColors.textSecondary)),
              ),
              Expanded(
                child: GestureDetector(
                  onTap: () => _pickTime(isStart: false),
                  child: _Row(
                      icon: Icons.access_time_filled, label: _endTime),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Location
          _Label('מיקום (אופציונלי)'),
          const SizedBox(height: 8),
          TextField(
            controller: _locationController,
            textDirection: TextDirection.rtl,
            decoration: const InputDecoration(hintText: 'כתובת או שם מקום'),
          ),
          const SizedBox(height: 16),

          // Notes
          _Label('הערות'),
          const SizedBox(height: 8),
          TextField(
            controller: _notesController,
            textDirection: TextDirection.rtl,
            maxLines: 3,
            decoration: const InputDecoration(hintText: 'הערות...'),
          ),

          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const Icon(Icons.lock_outline,
                    size: 14, color: AppColors.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'אירועים קשיחים אינם זזים אוטומטית — הם תמיד מוגנים',
                    style: GoogleFonts.assistant(
                      fontSize: 12,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }
}

class _Label extends StatelessWidget {
  final String text;
  const _Label(this.text);

  @override
  Widget build(BuildContext context) => Text(
        text,
        style: GoogleFonts.assistant(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: AppColors.textSecondary,
        ),
      );
}

class _Row extends StatelessWidget {
  final IconData icon;
  final String label;
  const _Row({required this.icon, required this.label});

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
            Text(label,
                style: GoogleFonts.assistant(
                    fontSize: 14, color: AppColors.textPrimary)),
          ],
        ),
      );
}
