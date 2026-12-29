import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:drift/drift.dart';

import '../../../core/database/database.dart';
import '../../../core/services/notifications_service.dart';
import '../data/reminder_providers.dart';
import '../data/reminder_repository.dart';

class AddReminderScreen extends ConsumerStatefulWidget {
  const AddReminderScreen({super.key});

  @override
  ConsumerState<AddReminderScreen> createState() => _AddReminderScreenState();
}

class _AddReminderScreenState extends ConsumerState<AddReminderScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  int? _categoryId;
  int? _familyMemberId;
  DateTime _dueDate = DateTime.now().add(const Duration(days: 7));
  String _recurrence = 'none';
  String? _attachmentPath;
  List<Category> _categories = [];
  List<FamilyMember> _members = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final repo = ref.read(reminderRepositoryProvider);
    final cats = await repo.getAllCategories();
    final members = await repo.getAllFamilyMembers();
    setState(() {
      _categories = cats;
      _members = members;
      if (cats.isNotEmpty) _categoryId = cats.first.id;
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _dueDate = picked);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_categoryId == null) return;

    final repo = ref.read(reminderRepositoryProvider);
    final companion = ReminderRepository.createCompanion(
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim().isEmpty ? null : _descriptionController.text.trim(),
      categoryId: _categoryId!,
      familyMemberId: _familyMemberId,
      dueDate: _dueDate,
      recurrence: _recurrence,
      attachmentPath: _attachmentPath,
    );
    final id = await repo.insertReminder(companion);
    final alertDays = [90, 30, 15, 7, 3, 1, 0];
    for (final d in alertDays) {
      await repo.insertAlert(ReminderAlertsCompanion.insert(
        reminderId: id,
        daysBefore: d,
        isEnabled: Value(true),
      ));
    }
    final reminder = await repo.getReminderById(id);
    if (reminder != null) {
      await notificationsService.scheduleForReminder(
        reminder.uuid,
        reminder.title,
        reminder.dueDate,
        alertDays,
      );
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vencimento cadastrado!')),
      );
      _titleController.clear();
      _descriptionController.clear();
      setState(() => _dueDate = DateTime.now().add(const Duration(days: 7)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final dateFmt = DateFormat('dd/MM/yyyy');

    return Scaffold(
      appBar: AppBar(title: const Text('Novo Vencimento')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _titleController,
              decoration: const InputDecoration(labelText: 'Título', border: OutlineInputBorder()),
              validator: (v) => v == null || v.trim().isEmpty ? 'Informe o título' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _descriptionController,
              decoration: const InputDecoration(labelText: 'Descrição (opcional)', border: OutlineInputBorder()),
              maxLines: 3,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              value: _categoryId,
              decoration: const InputDecoration(labelText: 'Categoria', border: OutlineInputBorder()),
              items: _categories.map((c) => DropdownMenuItem(value: c.id, child: Text(c.name))).toList(),
              onChanged: (v) => setState(() => _categoryId = v),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<int?>(
              value: _familyMemberId,
              decoration: const InputDecoration(labelText: 'Responsável (opcional)', border: OutlineInputBorder()),
              items: [
                const DropdownMenuItem(value: null, child: Text('Nenhum')),
                ..._members.map((m) => DropdownMenuItem(value: m.id, child: Text(m.name))),
              ],
              onChanged: (v) => setState(() => _familyMemberId = v),
            ),
            const SizedBox(height: 12),
            ListTile(
              title: const Text('Data de vencimento'),
              subtitle: Text(dateFmt.format(_dueDate)),
              trailing: const Icon(Icons.calendar_today),
              onTap: _pickDate,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8), side: BorderSide(color: Colors.grey.shade400)),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: _recurrence,
              decoration: const InputDecoration(labelText: 'Recorrência', border: OutlineInputBorder()),
              items: const [
                DropdownMenuItem(value: 'none', child: Text('Nenhuma')),
                DropdownMenuItem(value: 'monthly', child: Text('Mensal')),
                DropdownMenuItem(value: 'yearly', child: Text('Anual')),
              ],
              onChanged: (v) => setState(() => _recurrence = v!),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () async {
                final picker = ImagePicker();
                final file = await picker.pickImage(source: ImageSource.gallery);
                if (file != null) setState(() => _attachmentPath = file.path);
              },
              icon: const Icon(Icons.attach_file),
              label: Text(_attachmentPath == null ? 'Anexar foto/documento' : 'Anexo selecionado'),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _save,
              icon: const Icon(Icons.save),
              label: const Text('Salvar'),
            ),
          ],
        ),
      ),
    );
  }
}