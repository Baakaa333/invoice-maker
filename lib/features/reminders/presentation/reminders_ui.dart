import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_theme.dart';
import '../data/reminder_repository.dart';
import '../services/notification_service.dart';

String _formatReminderTime(DateTime dt) {
  return DateFormat('dd MMM yyyy, hh:mm a').format(dt);
}

Color _categoryColor(ReminderCategory cat) {
  return switch (cat) {
    ReminderCategory.invoice => AppTheme.primaryIndigo,
    ReminderCategory.party => AppTheme.emeraldGreen,
    ReminderCategory.order => const Color(0xFF7C3AED),
    ReminderCategory.inventory => AppTheme.amberWarning,
    ReminderCategory.expense => AppTheme.roseRed,
    ReminderCategory.general => const Color(0xFF475569),
  };
}

class AddReminderDialog extends ConsumerStatefulWidget {
  const AddReminderDialog({
    super.key,
    this.initialTitle = '',
    this.initialCategory = ReminderCategory.general,
    this.linkedId,
    this.initialDueAt,
    this.initialNotes = '',
  });

  final String initialTitle;
  final ReminderCategory initialCategory;
  final int? linkedId;
  final DateTime? initialDueAt;
  final String initialNotes;

  static Future<void> show(
    BuildContext context, {
    String initialTitle = '',
    ReminderCategory initialCategory = ReminderCategory.general,
    int? linkedId,
    DateTime? initialDueAt,
    String initialNotes = '',
  }) {
    return showDialog<void>(
      context: context,
      builder: (_) => AddReminderDialog(
        initialTitle: initialTitle,
        initialCategory: initialCategory,
        linkedId: linkedId,
        initialDueAt: initialDueAt,
        initialNotes: initialNotes,
      ),
    );
  }

  @override
  ConsumerState<AddReminderDialog> createState() => _AddReminderDialogState();
}

class _AddReminderDialogState extends ConsumerState<AddReminderDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _notesController;
  late ReminderCategory _category;
  late DateTime _dueAt;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.initialTitle);
    _notesController = TextEditingController(text: widget.initialNotes);
    _category = widget.initialCategory;
    _dueAt = widget.initialDueAt ?? DateTime.now().add(const Duration(days: 1));
  }

  @override
  void dispose() {
    _titleController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickDateTime() async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _dueAt,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 365 * 5)),
    );
    if (pickedDate == null || !mounted) return;

    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_dueAt),
    );
    if (!mounted) return;
    setState(() {
      _dueAt = DateTime(
        pickedDate.year,
        pickedDate.month,
        pickedDate.day,
        pickedTime?.hour ?? _dueAt.hour,
        pickedTime?.minute ?? _dueAt.minute,
      );
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      // Request notification permission directly from the user click gesture.
      final granted =
          await DeviceNotificationService.instance.requestPermission();
      await ref.read(remindersProvider.notifier).add(
            AppReminder(
              title: _titleController.text.trim(),
              category: _category,
              linkedId: widget.linkedId,
              dueAt: _dueAt,
              notes: _notesController.text.trim(),
              createdAt: DateTime.now(),
            ),
          );
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            granted
                ? 'Device notification scheduled for ${_formatReminderTime(_dueAt)}.'
                : 'Reminder saved for ${_formatReminderTime(_dueAt)} (enable device notifications to get alerts).',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add reminder'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _titleController,
                  autofocus: true,
                  decoration: const InputDecoration(
                    labelText: 'Reminder title *',
                    hintText: 'e.g. Follow up INV-0001 or Restock paper',
                  ),
                  validator: (val) => (val == null || val.trim().isEmpty)
                      ? 'Enter a title'
                      : null,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<ReminderCategory>(
                  initialValue: _category,
                  decoration: const InputDecoration(labelText: 'Category'),
                  items: ReminderCategory.values
                      .map(
                        (c) => DropdownMenuItem(
                          value: c,
                          child: Text(c.label),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _category = v);
                  },
                ),
                const SizedBox(height: 12),
                InkWell(
                  onTap: _pickDateTime,
                  borderRadius: BorderRadius.circular(12),
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Date & time',
                      suffixIcon: Icon(Icons.schedule_rounded, size: 18),
                    ),
                    child: Text(
                      _formatReminderTime(_dueAt),
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontFeatures: AppTheme.tabularNums,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _notesController,
                  minLines: 2,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Notes (optional)',
                    alignLabelWithHint: true,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton.icon(
          onPressed: _saving ? null : _save,
          icon: const Icon(Icons.notifications_active_outlined, size: 18),
          label: Text(_saving ? 'Saving...' : 'Save reminder'),
        ),
      ],
    );
  }
}

enum _ReminderFilter { all, pending, overdue, done }

class RemindersScreen extends ConsumerStatefulWidget {
  const RemindersScreen({super.key});

  @override
  ConsumerState<RemindersScreen> createState() => _RemindersScreenState();
}

class _RemindersScreenState extends ConsumerState<RemindersScreen> {
  _ReminderFilter _filter = _ReminderFilter.pending;

  @override
  Widget build(BuildContext context) {
    final remindersAsync = ref.watch(remindersProvider);
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Reminders'),
        actions: [
          IconButton(
            tooltip: 'Send test device notification',
            onPressed: () async {
              final ok =
                  await DeviceNotificationService.instance.requestPermission();
              if (!context.mounted) return;
              if (!ok) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Allow notifications in your browser/device settings first.',
                    ),
                  ),
                );
                return;
              }
              await DeviceNotificationService.instance.showNow(
                id: 999999,
                title: 'Arish Craft Invoice',
                body: 'Device notifications are enabled and working.',
              );
            },
            icon: const Icon(Icons.notifications_active_outlined),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton.icon(
              onPressed: () => AddReminderDialog.show(context),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Add reminder'),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 880),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final f in _ReminderFilter.values) ...[
                          ChoiceChip(
                            label: Text(
                              switch (f) {
                                _ReminderFilter.all => 'All',
                                _ReminderFilter.pending => 'Pending',
                                _ReminderFilter.overdue => 'Overdue',
                                _ReminderFilter.done => 'Done',
                              },
                            ),
                            selected: _filter == f,
                            onSelected: (_) => setState(() => _filter = f),
                          ),
                          const SizedBox(width: 8),
                        ],
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: remindersAsync.when(
                    loading: () =>
                        const Center(child: CircularProgressIndicator()),
                    error: (e, _) => Center(child: Text('Error: $e')),
                    data: (all) {
                      final filtered = all.where((r) {
                        return switch (_filter) {
                          _ReminderFilter.all => true,
                          _ReminderFilter.pending => !r.isDone,
                          _ReminderFilter.overdue => r.isOverdue,
                          _ReminderFilter.done => r.isDone,
                        };
                      }).toList();

                      if (filtered.isEmpty) {
                        return Center(
                          child: Padding(
                            padding: const EdgeInsets.all(28),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.notifications_none_rounded,
                                  size: 44,
                                  color: colorScheme.onSurfaceVariant,
                                ),
                                const SizedBox(height: 12),
                                const Text(
                                  'No reminders here',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Add reminders for invoices, parties, stock restocks, expenses, or general tasks.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                FilledButton.icon(
                                  onPressed: () =>
                                      AddReminderDialog.show(context),
                                  icon: const Icon(Icons.add_rounded, size: 18),
                                  label: const Text('Add first reminder'),
                                ),
                              ],
                            ),
                          ),
                        );
                      }

                      return ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                        itemCount: filtered.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (context, idx) =>
                            _ReminderTileCard(reminder: filtered[idx]),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class DashboardRemindersCard extends ConsumerWidget {
  const DashboardRemindersCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reminders = ref.watch(remindersProvider).valueOrNull ?? const [];
    final pending = reminders.where((r) => !r.isDone).toList();
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 10,
              runSpacing: 8,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.notifications_active_outlined,
                      size: 19,
                      color: AppTheme.primaryIndigo,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Reminders (${pending.length})',
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const RemindersScreen(),
                        ),
                      ),
                      child: const Text('View all'),
                    ),
                    FilledButton.tonalIcon(
                      onPressed: () => AddReminderDialog.show(context),
                      icon: const Icon(Icons.add_rounded, size: 17),
                      label: const Text('Add'),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (pending.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  'No pending reminders — tap Add to track invoices, parties, stock, or expenses.',
                  style: TextStyle(color: colorScheme.onSurfaceVariant),
                ),
              )
            else
              for (final r in pending.take(4))
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: _ReminderRow(reminder: r),
                ),
          ],
        ),
      ),
    );
  }
}

class _ReminderTileCard extends ConsumerWidget {
  const _ReminderTileCard({required this.reminder});

  final AppReminder reminder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: _ReminderRow(reminder: reminder),
      ),
    );
  }
}

class _ReminderRow extends ConsumerWidget {
  const _ReminderRow({required this.reminder});

  final AppReminder reminder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final catColor = _categoryColor(reminder.category);
    final overdue = reminder.isOverdue;

    return Row(
      children: [
        Checkbox(
          value: reminder.isDone,
          onChanged: reminder.id == null
              ? null
              : (val) => ref
                  .read(remindersProvider.notifier)
                  .toggleDone(reminder.id!, val ?? false),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 4,
                children: [
                  Text(
                    reminder.title,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      decoration:
                          reminder.isDone ? TextDecoration.lineThrough : null,
                      color: reminder.isDone
                          ? colorScheme.onSurfaceVariant
                          : colorScheme.onSurface,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: catColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      reminder.category.label,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: catColor,
                      ),
                    ),
                  ),
                  if (overdue)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.roseSoft,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Text(
                        'Overdue',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.roseRed,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                '${_formatReminderTime(reminder.dueAt)}'
                '${reminder.notes.isNotEmpty ? '  •  ${reminder.notes}' : ''}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  color: overdue
                      ? AppTheme.roseRed
                      : colorScheme.onSurfaceVariant,
                  fontFeatures: AppTheme.tabularNums,
                ),
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: 'Delete reminder',
          onPressed: reminder.id == null
              ? null
              : () =>
                  ref.read(remindersProvider.notifier).remove(reminder.id!),
          icon: const Icon(
            Icons.delete_outline_rounded,
            size: 19,
            color: AppTheme.roseRed,
          ),
        ),
      ],
    );
  }
}
