import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../reminders/data/reminder_repository.dart';
import '../../../core/providers.dart';
import '../../../core/database/database.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final remindersAsync = ref.watch(remindersStreamProvider);

    return Scaffold(
      body: SafeArea(
        child: remindersAsync.when(
          data: (reminders) {
            final active = reminders.where((r) => r.status == 'active').toList();
            final overdue = active.where((r) => ReminderRepository.computeStatus(r) == 'overdue').length;
            final today = active.where((r) => ReminderRepository.computeStatus(r) == 'today').length;
            final soon = active.where((r) => ReminderRepository.computeStatus(r) == 'soon').length;
            final ok = active.where((r) => ReminderRepository.computeStatus(r) == 'ok').length;
            final completed = reminders.where((r) => r.status == 'completed').length;

            return CustomScrollView(
              slivers: [
                SliverAppBar(
                  expandedHeight: 120,
                  floating: false,
                  pinned: true,
                  backgroundColor: Theme.of(context).scaffoldBackgroundColor,
                  flexibleSpace: FlexibleSpaceBar(
                    title: const Text('Vence Quando?'),
                    titlePadding: const EdgeInsets.only(left: 20, bottom: 16),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.all(20),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate([
                      _HeroCard(total: reminders.length, overdue: overdue),
                      const SizedBox(height: 20),
                      Text('Resumo', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 12),
                      _GridStats(overdue: overdue, today: today, soon: soon, ok: ok, completed: completed),
                      const SizedBox(height: 20),
                      Text('Próximos vencimentos', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 12),
                      ...active.take(5).map((r) => _ReminderTile(r: r)),
                    ]),
                  ),
                ),
              ],
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Text('Erro: $e')),
        ),
      ),
    );
  }
}

class _HeroCard extends StatelessWidget {
  final int total;
  final int overdue;
  const _HeroCard({required this.total, required this.overdue});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF007AFF), Color(0xFF5856D6)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: const Color(0xFF007AFF).withValues(alpha: 0.3), blurRadius: 20, offset: const Offset(0, 8))],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Total de registros', style: TextStyle(color: Colors.white70, fontSize: 14)),
                const SizedBox(height: 4),
                Text('$total', style: const TextStyle(color: Colors.white, fontSize: 40, fontWeight: FontWeight.w700, letterSpacing: -1)),
                const SizedBox(height: 8),
                Text(overdue > 0 ? '$overdue vencido${overdue > 1 ? "s" : ""}' : 'Tudo em dia', style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w500)),
              ],
            ),
          ),
          const Icon(Icons.calendar_today, color: Colors.white, size: 48),
        ],
      ),
    );
  }
}

class _GridStats extends StatelessWidget {
  final int overdue, today, soon, ok, completed;
  const _GridStats({required this.overdue, required this.today, required this.soon, required this.ok, required this.completed});

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 1.8,
      children: [
        _StatTile(label: 'Vencidos', value: overdue, color: const Color(0xFFFF3B30), icon: Icons.warning_rounded),
        _StatTile(label: 'Vence hoje', value: today, color: const Color(0xFFFF9500), icon: Icons.today_rounded),
        _StatTile(label: 'Próximos', value: soon, color: const Color(0xFFFFCC00), icon: Icons.schedule_rounded),
        _StatTile(label: 'Em dia', value: ok, color: const Color(0xFF34C759), icon: Icons.check_circle_rounded),
      ],
    );
  }
}

class _StatTile extends StatelessWidget {
  final String label;
  final int value;
  final Color color;
  final IconData icon;
  const _StatTile({required this.label, required this.value, required this.color, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('$value', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
                Text(label, style: TextStyle(fontSize: 11, color: Colors.grey.shade600), overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ReminderTile extends StatelessWidget {
  final Reminder r;
  const _ReminderTile({required this.r});

  @override
  Widget build(BuildContext context) {
    final status = ReminderRepository.computeStatus(r);
    Color color;
    switch (status) {
      case 'overdue': color = const Color(0xFFFF3B30); break;
      case 'today': color = const Color(0xFFFF9500); break;
      case 'soon': color = const Color(0xFFFFCC00); break;
      default: color = const Color(0xFF34C759);
    }
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Container(width: 4, height: 40, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2))),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(r.title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
                Text('${r.dueDate.day.toString().padLeft(2,'0')}/${r.dueDate.month.toString().padLeft(2,'0')}/${r.dueDate.year}', style: TextStyle(fontSize: 13, color: Colors.grey.shade600)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}