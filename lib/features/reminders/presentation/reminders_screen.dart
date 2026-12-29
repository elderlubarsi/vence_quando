import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/providers.dart';
import '../data/reminder_repository.dart';

class RemindersScreen extends ConsumerWidget {
  const RemindersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final remindersAsync = ref.watch(remindersStreamProvider);
    final dateFmt = DateFormat('dd/MM/yyyy');

    return Scaffold(
      appBar: AppBar(title: const Text('Agenda')),
      body: remindersAsync.when(
        data: (reminders) {
          final active = reminders.where((r) => r.status == 'active').toList()
            ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
          if (active.isEmpty) {
            return const Center(child: Text('Nenhum vencimento cadastrado.'));
          }
          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: active.length,
            itemBuilder: (ctx, i) {
              final r = active[i];
              final status = ReminderRepository.computeStatus(r);
              Color color;
              String label;
              switch (status) {
                case 'overdue':
                  color = Colors.red;
                  label = 'Vencido';
                  break;
                case 'today':
                  color = Colors.orange;
                  label = 'Vence hoje';
                  break;
                case 'soon':
                  color = Colors.amber;
                  label = 'Próximo';
                  break;
                default:
                  color = Colors.green;
                  label = 'Em dia';
              }
              return Card(
                child: ListTile(
                  onTap: () => context.go('/edit/${r.id}'),
                  leading: CircleAvatar(backgroundColor: color.withValues(alpha: 0.15), child: Icon(Icons.event, color: color)),
                  title: Text(r.title),
                  subtitle: Text('${dateFmt.format(r.dueDate)} • $label'),
                  trailing: PopupMenuButton<String>(
                    onSelected: (v) async {
                      final repo = ref.read(reminderRepositoryProvider);
                      if (v == 'complete') await repo.markCompleted(r.id);
                      if (v == 'archive') await repo.archiveReminder(r.id);
                      if (v == 'delete') await repo.deleteReminder(r.id);
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'complete', child: Text('Concluir')),
                      PopupMenuItem(value: 'archive', child: Text('Arquivar')),
                      PopupMenuItem(value: 'delete', child: Text('Excluir')),
                    ],
                  ),
                ),
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Erro: $e')),
      ),
    );
  }
}