import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/database.dart';
import '../../../core/services/notifications_service.dart';

class ReminderRepository {
  final AppDatabase _db;
  ReminderRepository(this._db);

  Future<List<Reminder>> getAllReminders() => _db.select(_db.reminders).get();
  Future<List<Reminder>> getActiveReminders() =>
      (_db.select(_db.reminders)..where((r) => r.status.equals('active'))).get();
  Future<List<Reminder>> getCompletedReminders() =>
      (_db.select(_db.reminders)..where((r) => r.status.equals('completed'))).get();
  Future<List<Reminder>> getArchivedReminders() =>
      (_db.select(_db.reminders)..where((r) => r.status.equals('archived'))).get();

  Future<Reminder?> getReminderById(int id) =>
      (_db.select(_db.reminders)..where((r) => r.id.equals(id))).getSingleOrNull();

  Future<int> insertReminder(RemindersCompanion companion) =>
      _db.into(_db.reminders).insert(companion);

  Future<bool> updateReminder(RemindersCompanion companion) =>
      _db.update(_db.reminders).write(companion).then((rows) => rows > 0);

  Future<int> deleteReminder(int id) =>
      (_db.delete(_db.reminders)..where((r) => r.id.equals(id))).go();

  Future<void> markCompleted(int id) async {
    final reminder = await getReminderById(id);
    if (reminder == null) return;

    if (reminder.recurrence != 'none') {
      final nextDue = _nextDueDate(reminder.dueDate, reminder.recurrence);
      await (_db.update(_db.reminders)..where((r) => r.id.equals(id))).write(
        RemindersCompanion(
          status: const Value('active'),
          dueDate: Value(nextDue),
          completedAt: const Value.absent(),
          updatedAt: Value(DateTime.now()),
        ),
      );
      final updated = await getReminderById(id);
      if (updated != null) {
        final alerts = await getAlertsForReminder(id);
        await notificationsService.scheduleForReminder(
          updated.uuid,
          updated.title,
          updated.dueDate,
          alerts.map((a) => a.daysBefore).toList(),
        );
      }
    } else {
      await (_db.update(_db.reminders)..where((r) => r.id.equals(id))).write(
        RemindersCompanion(
          status: const Value('completed'),
          completedAt: Value(DateTime.now()),
          updatedAt: Value(DateTime.now()),
        ),
      );
    }
  }

  static DateTime _nextDueDate(DateTime due, String recurrence) {
    switch (recurrence) {
      case 'monthly':
        return DateTime(due.year, due.month + 1, due.day);
      case 'yearly':
        return DateTime(due.year + 1, due.month, due.day);
      default:
        return due;
    }
  }

  Future<void> archiveReminder(int id) async {
    await (_db.update(_db.reminders)..where((r) => r.id.equals(id))).write(
      RemindersCompanion(
        status: const Value('archived'),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> renewReminder(int id, DateTime newDueDate) async {
    await (_db.update(_db.reminders)..where((r) => r.id.equals(id))).write(
      RemindersCompanion(
        status: const Value('active'),
        dueDate: Value(newDueDate),
        completedAt: const Value.absent(),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<List<Category>> getAllCategories() => _db.select(_db.categories).get();
  Future<List<FamilyMember>> getAllFamilyMembers() => _db.select(_db.familyMembers).get();
  Future<int> insertFamilyMember(FamilyMembersCompanion c) => _db.into(_db.familyMembers).insert(c);

  Future<List<ReminderAlert>> getAlertsForReminder(int reminderId) =>
      (_db.select(_db.reminderAlerts)..where((a) => a.reminderId.equals(reminderId))).get();

  Future<int> insertAlert(ReminderAlertsCompanion c) =>
      _db.into(_db.reminderAlerts).insert(c);

  Future<bool> updateAlert(ReminderAlertsCompanion c) =>
      _db.update(_db.reminderAlerts).replace(c);

  Future<int> deleteAlert(int id) =>
      (_db.delete(_db.reminderAlerts)..where((a) => a.id.equals(id))).go();

  Future<int> deleteAlertsForReminder(int reminderId) =>
      (_db.delete(_db.reminderAlerts)..where((a) => a.reminderId.equals(reminderId))).go();

  static String computeStatus(Reminder r) {
    if (r.status == 'completed') return 'completed';
    if (r.status == 'archived') return 'archived';
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final due = DateTime(r.dueDate.year, r.dueDate.month, r.dueDate.day);
    if (due.isBefore(today)) return 'overdue';
    if (due.isAtSameMomentAs(today)) return 'today';
    final diff = due.difference(today).inDays;
    if (diff <= 7) return 'soon';
    return 'ok';
  }

  static RemindersCompanion createCompanion({
    required String title,
    String? description,
    required int categoryId,
    int? familyMemberId,
    required DateTime dueDate,
    String recurrence = 'none',
    String? attachmentPath,
  }) {
    final now = DateTime.now();
    return RemindersCompanion.insert(
      uuid: const Uuid().v4(),
      title: title,
      description: Value(description),
      categoryId: categoryId,
      familyMemberId: Value(familyMemberId),
      dueDate: dueDate,
      recurrence: Value(recurrence),
      attachmentPath: Value(attachmentPath),
      createdAt: now,
      updatedAt: now,
    );
  }
}