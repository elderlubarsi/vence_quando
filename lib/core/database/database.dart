import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

import 'tables.dart';

part 'database.g.dart';

@DriftDatabase(tables: [Categories, FamilyMembers, Reminders, ReminderAlerts])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (Migrator m) async {
          await m.createAll();
          await _seedDefaultCategories();
        },
      );

  Future<void> _seedDefaultCategories() async {
    final defaultCategories = [
      CategoriesCompanion.insert(name: 'Documentos', icon: 'description', color: 0xFF3B82F6, createdAt: DateTime.now()),
      CategoriesCompanion.insert(name: 'Veículos', icon: 'directions_car', color: 0xFFEF4444, createdAt: DateTime.now()),
      CategoriesCompanion.insert(name: 'Casa', icon: 'home', color: 0xFF10B981, createdAt: DateTime.now()),
      CategoriesCompanion.insert(name: 'Garantias', icon: 'shield', color: 0xFFF59E0B, createdAt: DateTime.now()),
      CategoriesCompanion.insert(name: 'Contas', icon: 'receipt', color: 0xFF8B5CF6, createdAt: DateTime.now()),
      CategoriesCompanion.insert(name: 'Assinaturas', icon: 'subscriptions', color: 0xFFEC4899, createdAt: DateTime.now()),
      CategoriesCompanion.insert(name: 'Saúde', icon: 'medical_services', color: 0xFF06B6D4, createdAt: DateTime.now()),
      CategoriesCompanion.insert(name: 'Outros', icon: 'more_horiz', color: 0xFF6B7280, createdAt: DateTime.now()),
    ];
    await batch((b) {
      b.insertAll(categories, defaultCategories);
    });
  }
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, 'vence_quando.sqlite'));
    return NativeDatabase.createInBackground(file);
  });
}