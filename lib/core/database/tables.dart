import 'package:drift/drift.dart';

class Categories extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 50)();
  TextColumn get icon => text().withLength(min: 1, max: 50)();
  IntColumn get color => integer()();
  DateTimeColumn get createdAt => dateTime()();
}

class FamilyMembers extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 100)();
  TextColumn get relationship => text().nullable()();
  TextColumn get avatarPath => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
}

class Reminders extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get uuid => text().unique()();
  TextColumn get title => text().withLength(min: 1, max: 200)();
  TextColumn get description => text().nullable()();
  IntColumn get categoryId => integer().references(Categories, #id)();
  IntColumn get familyMemberId => integer().nullable().references(FamilyMembers, #id)();
  DateTimeColumn get dueDate => dateTime()();
  TextColumn get recurrence => text().withDefault(const Constant('none'))(); // none, monthly, yearly
  TextColumn get status => text().withDefault(const Constant('active'))(); // active, completed, archived
  TextColumn get attachmentPath => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get completedAt => dateTime().nullable()();
}

class ReminderAlerts extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get reminderId => integer().references(Reminders, #id, onDelete: KeyAction.cascade)();
  IntColumn get daysBefore => integer()();
  BoolColumn get isEnabled => boolean().withDefault(const Constant(true))();
}