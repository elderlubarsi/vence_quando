import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:drift/drift.dart';

import '../../../core/database/database.dart';
import '../../../core/services/notifications_service.dart';
import '../data/reminder_providers.dart';

class EditReminderScreen extends ConsumerStatefulWidget {
  final int reminderId;
  const EditReminderScreen({super.key, required this.reminderId});

  @override
  ConsumerState<EditReminderScreen> createState() => _EditReminderScreenState();
}

class _EditReminderScreenState extends ConsumerState<EditReminderScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  int? _categoryId;
  int? _familyMemberId;
  DateTime _dueDate = DateTime.now();
  DateTime _createdAt = DateTime.now();
  String _recurrence = 'none';
  String? _attachmentPath;
  List<Category> _categories = [];
  List<FamilyMember> _members = [];
  final Set<int> _alertDays = {};
  final _customAlertController = TextEditingController();

  static const _defaultDays = [90, 30, 15, 7, 3, 1, 0];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _customAlertController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final repo = ref.read(reminderRepositoryProvider);
    final reminder = await repo.getReminderById(widget.reminderId);
    if (reminder == null) {
      if (mounted) context.pop();
      return;
    }
    final cats = await repo.getAllCategories();
    final members = await repo.getAllFamilyMembers();
    final alerts = await repo.getAlertsForReminder(reminder.id);

    setState(() {
      _titleController.text = reminder.title;
      _descriptionController.text = reminder.description ?? '';
      _categoryId = reminder.categoryId;
      _familyMemberId = reminder.familyMemberId;
      _dueDate = reminder.dueDate;
      _createdAt = reminder.createdAt;
      _recurrence = reminder.recurrence;
      _attachmentPath = reminder.attachmentPath;
      _categories = cats;
      _members = members;
      _alertDays.addAll(alerts.map((a) => a.daysBefore));
    });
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

  void _toggleAlert(int day) {
    setState(() {
      if (_alertDays.contains(day)) _alertDays.remove(day);
      else _alertDays.add(day);
    });
  }

  void _addCustomAlert() {
    final d = int.tryParse(_customAlertController.text.trim());
    if (d == null || d < 0) return;
    setState(() {
      _alertDays.add(d);
      _customAlertController.clear();
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_categoryId == null) return;

    final repo = ref.read(reminderRepositoryProvider);
    final now = DateTime.now();

    await repo.updateReminder(RemindersCompanion(
      id: Value(widget.reminderId),
      title: Value(_titleController.text.trim()),
      description: Value(_descriptionController.text.trim().isEmpty
          ? null
          : _descriptionController.text.trim()),
      categoryId: Value(_categoryId!),
      familyMemberId: Value(_familyMemberId),
      dueDate: Value(_dueDate),
      createdAt: Value(_createdAt),
      recurrence: Value(_recurrence),
      attachmentPath: Value(_attachmentPath),
      updatedAt: Value(now),
    ));

    await repo.deleteAlertsForReminder(widget.reminderId);
    for (final d in _alertDays) {
      await repo.insertAlert(ReminderAlertsCompanion.insert(
        reminderId: widget.reminderId,
        daysBefore: d,
        isEnabled: Value(true),
      ));
    }

    final reminder = await repo.getReminderById(widget.reminderId);
    if (reminder != null) {
      await notificationsService.scheduleForReminder(
        reminder.uuid,
        reminder.title,
        reminder.dueDate,
        _alertDays.toList(),
      );
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vencimento atualizado!')),
      );
      context.pop();
    }
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final file = await picker.pickImage(source: ImageSource.gallery);
    if (file != null) setState(() => _attachmentPath = file.path);
  }

  @override
  Widget build(BuildContext context) {
    final dateFmt = DateFormat('dd/MM/yyyy');

    return Scaffold(
      appBar: AppBar(title: const Text('Editar Vencimento')),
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
            const Text('Alertas (dias antes)', style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ..._defaultDays.map((d) => FilterChip(
                  label: Text(d == 0 ? 'No dia' : '$d dias'),
                  selected: _alertDays.contains(d),
                  onSelected: (_) => _toggleAlert(d),
                )),
                InputChip(
                  label: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(width: 60, child: TextField(
                        controller: _customAlertController,
                        decoration: const InputDecoration(
                          isDense: true,
                          border: OutlineInputBorder(),
                          contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                        ),
                        keyboardType: TextInputType.number,
                      )),
                      const SizedBox(width: 6),
                      IconButton(icon: const Icon(Icons.add, size: 18), onPressed: _addCustomAlert, padding: EdgeInsets.zero, constraints: const BoxConstraints()),
                    ],
                  ),
                  onDeleted: () {},
                ),
                ..._alertDays.where((d) => !_defaultDays.contains(d)).map((d) => FilterChip(
                  label: Text('$d dias'),
                  selected: true,
                  onSelected: (_) => _toggleAlert(d),
                  deleteIcon: const Icon(Icons.close, size: 18),
                  onDeleted: () => _toggleAlert(d),
                )),
              ],
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _pickImage,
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
