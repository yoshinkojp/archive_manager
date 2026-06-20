import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../services/archive_models.dart';
import '../services/archive_service.dart';
import '../services/storage_paths.dart';
import '../widgets/password_dialog.dart';

class ExtractScreen extends StatefulWidget {
  const ExtractScreen({super.key});

  @override
  State<ExtractScreen> createState() => _ExtractScreenState();
}

class _ExtractScreenState extends State<ExtractScreen> {
  String? _pickedPath;
  String? _pickedName;
  bool _busy = false;
  ArchiveOperationResult? _result;

  Future<void> _pickFile() async {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ArchiveService.supportedExtractExtensions,
    );
    if (result == null || result.files.isEmpty) return;
    final file = result.files.first;
    if (file.path == null) return;
    setState(() {
      _pickedPath = file.path;
      _pickedName = file.name;
      _result = null;
    });
  }

  Future<void> _extract({String? password}) async {
    final path = _pickedPath;
    final name = _pickedName;
    if (path == null || name == null) return;

    setState(() => _busy = true);

    final extractedRoot = await StoragePaths.extractedRoot();
    final baseName = StoragePaths.sanitize(
      name.replaceAll(RegExp(r'\.(tar\.gz|tgz|zip|rar|tar|gz|cbz|cbr)$', caseSensitive: false), ''),
    );
    final destDir = '${extractedRoot.path}${Platform.pathSeparator}'
        '${baseName}_${DateTime.now().millisecondsSinceEpoch}';

    try {
      final result = await ArchiveService.extract(
        archivePath: path,
        destinationDir: destDir,
        password: password,
      );
      setState(() {
        _result = result;
        _busy = false;
      });
    } on ArchivePasswordException catch (e) {
      setState(() => _busy = false);
      if (!mounted) return;
      final entered = await showPasswordDialog(context, message: e.message);
      if (entered != null && entered.isNotEmpty) {
        await _extract(password: entered);
      }
    } on UnsupportedArchiveException catch (e) {
      setState(() {
        _busy = false;
        _result = ArchiveOperationResult.error(e.message);
      });
    } catch (e) {
      setState(() {
        _busy = false;
        _result = ArchiveOperationResult.error('解凍に失敗しました: $e');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('解凍する')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '対応形式: ZIP / RAR / TAR / TAR.GZ（パスワード付きZIP・RARにも対応）',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: _busy ? null : _pickFile,
              icon: const Icon(Icons.folder_open),
              label: Text(_pickedName ?? 'アーカイブファイルを選択'),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: (_busy || _pickedPath == null) ? null : () => _extract(),
              icon: const Icon(Icons.unarchive),
              label: const Text('解凍する'),
            ),
            const SizedBox(height: 24),
            if (_busy) const Center(child: CircularProgressIndicator()),
            if (_result != null) _ResultView(result: _result!),
          ],
        ),
      ),
    );
  }
}

class _ResultView extends StatelessWidget {
  final ArchiveOperationResult result;
  const _ResultView({required this.result});

  @override
  Widget build(BuildContext context) {
    if (!result.success) {
      return Card(
        color: Colors.red.shade50,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(result.errorMessage ?? '不明なエラーが発生しました'),
        ),
      );
    }
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: const [
                  Icon(Icons.check_circle, color: Colors.green),
                  SizedBox(width: 8),
                  Text('解凍が完了しました', style: TextStyle(fontWeight: FontWeight.bold)),
                ],
              ),
              const SizedBox(height: 8),
              Text('${result.extractedFiles.length} 個のファイルを展開しました:'),
              const SizedBox(height: 8),
              Expanded(
                child: ListView(
                  children: result.extractedFiles
                      .map((f) => ListTile(
                            dense: true,
                            leading: const Icon(Icons.insert_drive_file, size: 18),
                            title: Text(f, style: const TextStyle(fontSize: 13)),
                          ))
                      .toList(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
