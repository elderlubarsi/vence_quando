import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../../../core/database/database.dart';
import './backup_screen.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final membersAsync = ref.watch(familyMembersProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Ajustes')),
      body: membersAsync.when(
        data: (members) => _buildBody(context, members),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Erro: $e')),
      ),
    );
  }

  Widget _buildBody(BuildContext context, List<FamilyMember> members) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text('Familiares', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        _AddMemberRow(),
        const SizedBox(height: 12),
        ...members.map((m) => ListTile(
              leading: const CircleAvatar(child: Icon(Icons.person)),
              title: Text(m.name),
              subtitle: Text(m.relationship ?? ''),
            )),
        const Divider(height: 32),
        const Text('Aparência', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        _ThemeModeRow(),
        const SizedBox(height: 12),
        const Divider(height: 32),
        const Text('Backup', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        ListTile(
          leading: const Icon(Icons.backup),
          title: const Text('Backup / Restaurar'),
          subtitle: const Text('Exporte ou importe seus dados em JSON'),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const BackupScreen()),
            );
          },
        ),
        const Divider(height: 32),
        const Text('Sobre', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        const ListTile(
          leading: Icon(Icons.info_outline),
          title: Text('Vence Quando?'),
          subtitle: Text('v1.0.0 - 100% offline'),
        ),
      ],
    );
  }
}

class _ThemeModeRow extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(themeModeProvider);

    return ListTile(
      leading: const Icon(Icons.brightness_6),
      title: const Text('Tema'),
      trailing: DropdownButton<ThemeMode>(
        value: mode,
        onChanged: (m) async {
          if (m != null) await ref.read(themeModeProvider.notifier).set(m);
        },
        items: const [
          DropdownMenuItem(value: ThemeMode.system, child: Text('Sistema')),
          DropdownMenuItem(value: ThemeMode.light, child: Text('Claro')),
          DropdownMenuItem(value: ThemeMode.dark, child: Text('Escuro')),
        ],
      ),
    );
  }
}

class _AddMemberRow extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = TextEditingController();

    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: controller,
            decoration: const InputDecoration(
              labelText: 'Nome do familiar',
              border: OutlineInputBorder(),
            ),
            onSubmitted: (name) {
              if (name.trim().isEmpty) return;
              ref.read(reminderRepositoryProvider).insertFamilyMember(
                FamilyMembersCompanion.insert(
                  name: name.trim(),
                  createdAt: DateTime.now(),
                ),
              );
              controller.clear();
            },
          ),
        ),
        const SizedBox(width: 8),
        FilledButton(
          onPressed: () {
            if (controller.text.trim().isEmpty) return;
            ref.read(reminderRepositoryProvider).insertFamilyMember(
              FamilyMembersCompanion.insert(
                name: controller.text.trim(),
                createdAt: DateTime.now(),
              ),
            );
            controller.clear();
          },
          child: const Text('Adicionar'),
        ),
      ],
    );
  }
}