import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/providers.dart';

class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final remindersAsync = ref.watch(remindersStreamProvider);
    final dateFmt = DateFormat('dd/MM/yyyy');

    return Scaffold(
      appBar: AppBar(title: const Text('Histórico')),
      body: remindersAsync.when(
        data: (reminders) {
          final history = reminders.where((r) => r.status == 'completed' || r.status == 'archived').toList()
            ..sort((a, b) => (b.completedAt ?? b.updatedAt).compareTo(a.completedAt ?? a.updatedAt));
          if (history.isEmpty) {
            return const Center(child: Text('Nenhum item no histórico.'));
          }
          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: history.length,
            itemBuilder: (ctx, i) {
              final r = history[i];
              final isCompleted = r.status == 'completed';
              return Card(
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: (isCompleted ? Colors.teal : Colors.grey).withValues(alpha: 0.15),
                    child: Icon(isCompleted ? Icons.check : Icons.archive, color: isCompleted ? Colors.teal : Colors.grey),
                  ),
                  title: Text(r.title),
                  subtitle: Text('${dateFmt.format(r.dueDate)} • ${isCompleted ? "Concluído" : "Arquivado"}'),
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