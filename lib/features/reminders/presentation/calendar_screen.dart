import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/providers.dart';
import '../data/reminder_repository.dart';
import '../../../core/database/database.dart';

class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  DateTime _focused = DateTime.now();

  List<Reminder> _remindersForMonth(DateTime month, AsyncValue<List<Reminder>> async) {
    return async.value?.where((r) {
      if (r.status != 'active') return false;
      return r.dueDate.year == month.year && r.dueDate.month == month.month;
    }).toList() ?? [];
  }

  String _monthName(DateTime d) {
    const m = ['janeiro','fevereiro','março','abril','maio','junho','julho','agosto','setembro','outubro','novembro','dezembro'];
    return '${m[d.month-1]} ${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    final remindersAsync = ref.watch(remindersStreamProvider);
    final reminders = _remindersForMonth(_focused, remindersAsync);
    final daysInMonth = DateTime(_focused.year, _focused.month + 1, 0).day;
    final firstWeekday = DateTime(_focused.year, _focused.month, 1).weekday;

    return Scaffold(
      appBar: AppBar(title: const Text('Calendário')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(_monthName(_focused), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                Row(children: [
                  IconButton(icon: const Icon(Icons.chevron_left), onPressed: () => setState(() => _focused = DateTime(_focused.year, _focused.month - 1))),
                  IconButton(icon: const Icon(Icons.chevron_right), onPressed: () => setState(() => _focused = DateTime(_focused.year, _focused.month + 1))),
                ]),
              ],
            ),
          ),
          SizedBox(
            height: 320,
            child: GridView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 7, childAspectRatio: 1.1),
              itemCount: 35 + daysInMonth - firstWeekday,
              itemBuilder: (ctx, i) {
                if (i < firstWeekday - 1) return const SizedBox();
                final day = i - (firstWeekday - 1) + 1;
                final d = DateTime(_focused.year, _focused.month, day);
                final dayReminders = reminders.where((r) => DateTime(r.dueDate.year, r.dueDate.month, r.dueDate.day).isAtSameMomentAs(d)).toList();
                final statuses = dayReminders.map((r) => ReminderRepository.computeStatus(r)).toSet();
                Color dotColor = Colors.green;
                if (statuses.contains('overdue')) dotColor = Colors.red;
                else if (statuses.contains('today')) dotColor = Colors.orange;
                else if (statuses.contains('soon')) dotColor = Colors.amber;
                return Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      decoration: BoxDecoration(color: d.isSameDate(DateTime.now()) ? Colors.blue : null, shape: BoxShape.circle),
                      child: Center(child: Text('$day')),
                    ),
                    if (dayReminders.isNotEmpty) Container(margin: const EdgeInsets.only(top: 4), height: 6, width: 6, decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle)),
                  ],
                );
              },
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: reminders.isEmpty
                ? const Center(child: Text('Sem vencimentos neste mês.'))
                : ListView.builder(
                    itemCount: reminders.length,
                    itemBuilder: (ctx, i) {
                      final r = reminders[i];
                      return ListTile(title: Text(r.title), subtitle: Text(DateFormat('dd/MM/yyyy').format(r.dueDate)));
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

extension on DateTime {
  bool isSameDate(DateTime other) => year == other.year && month == other.month && day == other.day;
}