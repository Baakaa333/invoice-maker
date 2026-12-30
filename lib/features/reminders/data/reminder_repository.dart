import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../business_profile/presentation/providers/business_profile_providers.dart';
import '../services/notification_service.dart';

enum ReminderCategory {
  general('GENERAL', 'General'),
  invoice('INVOICE', 'Invoice'),
  party('PARTY', 'Party'),
  order('ORDER', 'Order'),
  inventory('INVENTORY', 'Inventory'),
  expense('EXPENSE', 'Expense');

  const ReminderCategory(this.dbValue, this.label);
  final String dbValue;
  final String label;

  static ReminderCategory fromDb(String? raw) {
    return ReminderCategory.values.firstWhere(
      (c) => c.dbValue == (raw ?? '').toUpperCase(),
      orElse: () => ReminderCategory.general,
    );
  }
}

class AppReminder {
  const AppReminder({
    this.id,
    required this.title,
    this.category = ReminderCategory.general,
    this.linkedId,
    required this.dueAt,
    this.notes = '',
    this.isDone = false,
    required this.createdAt,
  });

  final int? id;
  final String title;
  final ReminderCategory category;
  final int? linkedId;
  final DateTime dueAt;
  final String notes;
  final bool isDone;
  final DateTime createdAt;

  bool get isOverdue => !isDone && dueAt.isBefore(DateTime.now());

  factory AppReminder.fromMap(Map<String, Object?> map) {
    return AppReminder(
      id: map['id'] as int?,
      title: (map['title'] as String?) ?? '',
      category: ReminderCategory.fromDb(map['category'] as String?),
      linkedId: map['linked_id'] as int?,
      dueAt: DateTime.tryParse((map['due_at'] as String?) ?? '') ??
          DateTime.now(),
      notes: (map['notes'] as String?) ?? '',
      isDone: ((map['is_done'] as num?)?.toInt() ?? 0) == 1,
      createdAt: DateTime.tryParse((map['created_at'] as String?) ?? '') ??
          DateTime.now(),
    );
  }

  Map<String, Object?> toMap({bool includeId = false}) {
    return {
      if (includeId && id != null) 'id': id,
      'title': title.trim(),
      'category': category.dbValue,
      'linked_id': linkedId,
      'due_at': dueAt.toIso8601String(),
      'notes': notes.trim(),
      'is_done': isDone ? 1 : 0,
      'created_at': createdAt.toIso8601String(),
    };
  }
}

class ReminderRepository {
  const ReminderRepository(this._appDatabase);

  final AppDatabase _appDatabase;

  Future<List<AppReminder>> getReminders() async {
    final db = await _appDatabase.database;
    final rows = await db.query(
      AppDatabase.tableReminders,
      orderBy: 'is_done ASC, due_at ASC, id DESC',
    );
    return rows.map(AppReminder.fromMap).toList();
  }

  Future<int> createReminder(AppReminder reminder) async {
    final db = await _appDatabase.database;
    return db.insert(AppDatabase.tableReminders, reminder.toMap());
  }

  Future<void> setDone(int id, bool isDone) async {
    final db = await _appDatabase.database;
    await db.update(
      AppDatabase.tableReminders,
      {'is_done': isDone ? 1 : 0},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> deleteReminder(int id) async {
    final db = await _appDatabase.database;
    await db.delete(
      AppDatabase.tableReminders,
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}

final reminderRepositoryProvider = Provider<ReminderRepository>((ref) {
  return ReminderRepository(ref.watch(appDatabaseProvider));
});

class RemindersNotifier extends AsyncNotifier<List<AppReminder>> {
  @override
  Future<List<AppReminder>> build() async {
    final list = await ref.watch(reminderRepositoryProvider).getReminders();
    await DeviceNotificationService.instance.syncAll(list);
    return list;
  }

  Future<int> add(AppReminder reminder) async {
    final id = await ref.read(reminderRepositoryProvider).createReminder(reminder);
    final saved = AppReminder(
      id: id,
      title: reminder.title,
      category: reminder.category,
      linkedId: reminder.linkedId,
      dueAt: reminder.dueAt,
      notes: reminder.notes,
      isDone: reminder.isDone,
      createdAt: reminder.createdAt,
    );
    await DeviceNotificationService.instance.schedule(saved);
    ref.invalidateSelf();
    return id;
  }

  Future<void> toggleDone(int id, bool isDone) async {
    await ref.read(reminderRepositoryProvider).setDone(id, isDone);
    if (isDone) {
      await DeviceNotificationService.instance.cancel(id);
    }
    ref.invalidateSelf();
  }

  Future<void> remove(int id) async {
    await DeviceNotificationService.instance.cancel(id);
    await ref.read(reminderRepositoryProvider).deleteReminder(id);
    ref.invalidateSelf();
  }
}

final remindersProvider =
    AsyncNotifierProvider<RemindersNotifier, List<AppReminder>>(
  RemindersNotifier.new,
);

final pendingRemindersCountProvider = Provider<int>((ref) {
  final list = ref.watch(remindersProvider).valueOrNull ?? const [];
  return list.where((r) => !r.isDone).length;
});
