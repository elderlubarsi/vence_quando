import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;

import '../../../shared/services/backup_service.dart';

class BackupScreen extends ConsumerWidget {
  const BackupScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('Backup')),
      body: const _BackupBody(),
    );
  }
}

class _BackupBody extends StatefulWidget {
  const _BackupBody();

  @override
  State<_BackupBody> createState() => _BackupBodyState();
}

class _BackupBodyState extends State<_BackupBody> {
  List<FileSystemEntity> _backups = [];
  bool _exporting = false;
  bool _importing = false;

  @override
  void initState() {
    super.initState();
    _loadBackups();
  }

  Future<void> _loadBackups() async {
    final files = await backupService.listBackups();
    setState(() => _backups = files);
  }

  Future<void> _export() async {
    setState(() => _exporting = true);
    try {
      final path = await backupService.exportToFile();
      await _loadBackups();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Backup exportado: $path')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro ao exportar: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  Future<void> _import() async {
    setState(() => _importing = true);
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
      );
      if (result == null || result.files.single.path == null) return;

      final file = File(result.files.single.path!);
      final count = await backupService.importFromFile(file);
      await _loadBackups();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$count vencimento(s) importado(s) com sucesso!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro ao importar: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _importing = false);
    }
  }

  Future<void> _delete(FileSystemEntity file) async {
    await file.delete();
    await _loadBackups();
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text('Exportar backup', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        Text('Salva todos os vencimentos, categorias, familiares e alertas em um arquivo JSON.', style: TextStyle(color: Colors.grey.shade600, fontSize: 14)),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: _exporting ? null : _export,
          icon: _exporting ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.upload),
          label: const Text('Exportar backup'),
        ),
        const SizedBox(height: 24),
        const Text('Importar backup', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        Text('Selecione um arquivo JSON gerado por este app para restaurar seus dados.', style: TextStyle(color: Colors.grey.shade600, fontSize: 14)),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: _importing ? null : _import,
          icon: _importing ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.download),
          label: const Text('Importar backup'),
        ),
        const SizedBox(height: 24),
        const Text('Backups salvos', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        if (_backups.isEmpty)
          const Center(child: Text('Nenhum backup encontrado.'))
        else
          ..._backups.map((file) {
            final name = p.basename(file.path);
            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                title: Text(name),
                subtitle: Text(file.path),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline, color: Colors.red),
                  onPressed: () => _delete(file),
                ),
              ),
            );
          }),
      ],
    );
  }
}
