import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database.dart';
import '../../../core/database/providers.dart';
import 'reminder_repository.dart';

final reminderRepositoryProvider = Provider<ReminderRepository>((ref) {
  return ReminderRepository(ref.watch(databaseProvider));
});

final familyMembersProvider = FutureProvider<List<FamilyMember>>((ref) async {
  final repo = ref.watch(reminderRepositoryProvider);
  return repo.getAllFamilyMembers();
});

final reminderAlertsProvider = FutureProvider.family<List<ReminderAlert>, int>((ref, reminderId) async {
  final repo = ref.watch(reminderRepositoryProvider);
  return repo.getAlertsForReminder(reminderId);
});
