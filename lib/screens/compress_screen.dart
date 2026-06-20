import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../services/archive_models.dart';
import '../services/archive_service.dart';
import '../services/storage_paths.dart';

class CompressScreen extends StatefulWidget {
  const CompressScreen({super.key});

  @override
  State<CompressScreen> createState() => _CompressScreenState();
}

class _CompressScreenState extends State<CompressScreen> {
  final List<PlatformFile> _selectedFiles = [];
  final TextEditingController _zipNameController = TextEditingController(text: 'archive');
  final TextEditingController _passwordController = TextEditingController();
  bool _usePassword = false;
  bool _obscurePassword = true;
  bool _busy = false;
  ArchiveOperationResult? _result;

  @override
  void dispose() {
    _zipNameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _pickFiles() async {
    final result = await FilePicker.pickFiles(allowMultiple: true);
    if (result == null) return;
    setState(() {
      for (final f in result.files) {
        if (f.path != null && !_selectedFiles.any((e) => e.path == f.path)) {
          _selectedFiles.add(f);
        }
      }
      _result = null;
    });
  }

  Future<void> _compress() async {
    if (_selectedFiles.isEmpty) return;
    setState(() {
      _busy = true;
      _result = null;
    });

    final compressedRoot = await StoragePaths.compressedRoot();
    final zipName = StoragePaths.sanitize(
      _zipNameController.text.trim().isEmpty ? 'archive' : _zipNameController.text.trim(),
    );
    final outputPath =
        '${compressedRoot.path}${Platform.pathSeparator}${zipName}_${DateTime.now().millisecondsSinceEpoch}.zip';

    final result = await ArchiveService.compressToZip(
      filePaths: _selectedFiles.map((f) => f.path!).toList(),
      outputZipPath: outputPath,
      password: _usePassword ? _passwordController.text : null,
    );

    setState(() {
      _busy = false;
      _result = result;
    });
  }

  Future<void> _shareResult() async {
    final path = _result?.outputPath;
    if (path == null) return;
    await SharePlus.instance.share(ShareParams(files: [XFile(path)]));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('ZIPに圧縮する')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            OutlinedButton.icon(
              onPressed: _busy ? null : _pickFiles,
              icon: const Icon(Icons.add),
              label: const Text('圧縮するファイルを追加'),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: _selectedFiles.isEmpty
                  ? const Center(child: Text('まだファイルが選択されていません'))
                  : ListView.builder(
                      itemCount: _selectedFiles.length,
                      itemBuilder: (context, index) {
                        final file = _selectedFiles[index];
                        return ListTile(
                          dense: true,
                          leading: const Icon(Icons.insert_drive_file),
                          title: Text(file.name),
                          subtitle: Text(_formatSize(file.size)),
                          trailing: IconButton(
                            icon: const Icon(Icons.close),
                            onPressed: _busy
                                ? null
                                : () => setState(() => _selectedFiles.removeAt(index)),
                          ),
                        );
                      },
                    ),
            ),
            const Divider(),
            TextField(
              controller: _zipNameController,
              decoration: const InputDecoration(
                labelText: '保存するZIPファイル名',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('パスワードを設定する'),
              value: _usePassword,
              onChanged: (v) => setState(() => _usePassword = v),
            ),
            if (_usePassword)
              TextField(
                controller: _passwordController,
                obscureText: _obscurePassword,
                decoration: InputDecoration(
                  labelText: 'パスワード',
                  border: const OutlineInputBorder(),
                  suffixIcon: IconButton(
                    icon: Icon(_obscurePassword ? Icons.visibility : Icons.visibility_off),
                    onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                  ),
                ),
              ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: (_busy || _selectedFiles.isEmpty) ? null : _compress,
              icon: const Icon(Icons.archive),
              label: const Text('圧縮する'),
            ),
            const SizedBox(height: 16),
            if (_busy) const Center(child: CircularProgressIndicator()),
            if (_result != null) _buildResultBanner(),
          ],
        ),
      ),
    );
  }

  Widget _buildResultBanner() {
    final result = _result!;
    if (!result.success) {
      return Card(
        color: Colors.red.shade50,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(result.errorMessage ?? '不明なエラーが発生しました'),
        ),
      );
    }
    return Card(
      color: Colors.green.shade50,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            const Icon(Icons.check_circle, color: Colors.green),
            const SizedBox(width: 8),
            const Expanded(child: Text('ZIPファイルを作成しました')),
            TextButton.icon(
              onPressed: _shareResult,
              icon: const Icon(Icons.ios_share),
              label: const Text('共有'),
            ),
          ],
        ),
      ),
    );
  }

  String _formatSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / 1024 / 1024).toStringAsFixed(1)} MB';
  }
}
