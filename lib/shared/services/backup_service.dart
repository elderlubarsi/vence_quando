import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import '../../core/database/database.dart';
import '../../core/services/notifications_service.dart';
import '../../features/reminders/data/reminder_repository.dart';

class BackupService {
  BackupService._();
  static final BackupService instance = BackupService._();

  final _uuid = const Uuid();

  Future<Directory> _backupDir() async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(docs.path, 'backups'));
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  Future<List<FileSystemEntity>> listBackups() async {
    final dir = await _backupDir();
    if (!await dir.exists()) return [];
    return dir
        .listSync()
        .where((e) => p.extension(e.path) == '.json')
        .toList()
      ..sort((a, b) => b.statSync().modified.compareTo(a.statSync().modified));
  }

  Future<String> exportJson() async {
    final repo = ReminderRepository(AppDatabase());

    final categories = await repo.getAllCategories();
    final members = await repo.getAllFamilyMembers();
    final reminders = await repo.getAllReminders();

    final remindersData = <Map<String, dynamic>>[];

    for (final r in reminders) {
      final newUuid = _uuid.v4();
      final alerts = await repo.getAlertsForReminder(r.id);

      remindersData.add({
        'uuid': newUuid,
        'title': r.title,
        'description': r.description,
        'categoryId': r.categoryId,
        'familyMemberId': r.familyMemberId,
        'dueDate': r.dueDate.toIso8601String(),
        'recurrence': r.recurrence,
        'status': r.status,
        'attachmentPath': r.attachmentPath,
        'createdAt': r.createdAt.toIso8601String(),
        'updatedAt': r.updatedAt.toIso8601String(),
        'completedAt': r.completedAt?.toIso8601String(),
        'alerts': alerts.map((a) => {
          'daysBefore': a.daysBefore,
          'isEnabled': a.isEnabled,
        }).toList(),
      });
    }

    final export = {
      'version': 1,
      'exportedAt': DateTime.now().toIso8601String(),
      'categories': categories.map((c) => {
        'name': c.name,
        'icon': c.icon,
        'color': c.color,
        'createdAt': c.createdAt.toIso8601String(),
      }).toList(),
      'familyMembers': members.map((m) => {
        'name': m.name,
        'relationship': m.relationship,
        'avatarPath': m.avatarPath,
        'createdAt': m.createdAt.toIso8601String(),
      }).toList(),
      'reminders': remindersData,
    };

    return const JsonEncoder.withIndent('  ').convert(export);
  }

  Future<String> exportToFile() async {
    final json = await exportJson();
    final dir = await _backupDir();
    final fileName = 'vence_quando_backup_${DateTime.now().millisecondsSinceEpoch}.json';
    final file = File(p.join(dir.path, fileName));
    await file.writeAsString(json);
    return file.path;
  }

  Future<int> importFromJson(String json, {bool scheduleNotifications = true}) async {
    final data = jsonDecode(json) as Map<String, dynamic>;
    final version = data['version'] as int? ?? 1;

    if (version != 1) {
      throw Exception('Versão de backup não suportada: $version');
    }

    final db = AppDatabase();
    final repo = ReminderRepository(db);

    for (final c in (data['categories'] as List? ?? [])) {
      await db.into(db.categories).insert(
        CategoriesCompanion.insert(
          name: c['name'] as String,
          icon: c['icon'] as String? ?? 'more_horiz',
          color: c['color'] as int? ?? 0xFF6B7280,
          createdAt: _parseDate(c['createdAt']) ?? DateTime.now(),
        ),
      );
    }

    for (final m in (data['familyMembers'] as List? ?? [])) {
      await db.into(db.familyMembers).insert(
        FamilyMembersCompanion.insert(
          name: m['name'] as String,
          relationship: Value<String?>(m['relationship'] as String?),
          avatarPath: Value<String?>(m['avatarPath'] as String?),
          createdAt: _parseDate(m['createdAt']) ?? DateTime.now(),
        ),
      );
    }

    final importedReminderIds = <int>[];
    for (final r in (data['reminders'] as List? ?? [])) {
      final companion = RemindersCompanion.insert(
        uuid: _uuid.v4(),
        title: r['title'] as String,
        description: Value<String?>(r['description'] as String?),
        categoryId: r['categoryId'] as int,
        familyMemberId: Value<int?>(r['familyMemberId'] as int?),
        dueDate: _parseDate(r['dueDate']) ?? DateTime.now(),
        recurrence: Value<String>(r['recurrence'] as String? ?? 'none'),
        status: Value<String>(r['status'] as String? ?? 'active'),
        attachmentPath: Value<String?>(r['attachmentPath'] as String?),
        createdAt: _parseDate(r['createdAt']) ?? DateTime.now(),
        updatedAt: _parseDate(r['updatedAt']) ?? DateTime.now(),
        completedAt: Value<DateTime?>(_parseDate(r['completedAt'])),
      );
      final id = await db.into(db.reminders).insert(companion);
      importedReminderIds.add(id);

      final alerts = (r['alerts'] as List? ?? []);
      for (final a in alerts) {
        await db.into(db.reminderAlerts).insert(
          ReminderAlertsCompanion.insert(
            reminderId: id,
            daysBefore: a['daysBefore'] as int,
            isEnabled: Value<bool>(a['isEnabled'] as bool? ?? true),
          ),
        );
      }
    }

    if (scheduleNotifications) {
      for (final id in importedReminderIds) {
        final reminder = await repo.getReminderById(id);
        if (reminder == null) continue;
        final alerts = await repo.getAlertsForReminder(id);
        await notificationsService.scheduleForReminder(
          reminder.uuid,
          reminder.title,
          reminder.dueDate,
          alerts.map((a) => a.daysBefore).toList(),
        );
      }
    }

    return importedReminderIds.length;
  }

  Future<int> importFromFile(File file, {bool scheduleNotifications = true}) async {
    final json = await file.readAsString();
    return importFromJson(json, scheduleNotifications: scheduleNotifications);
  }

  DateTime? _parseDate(dynamic value) {
    if (value == null) return null;
    return DateTime.parse(value.toString());
  }
}

final backupService = BackupService.instance;
