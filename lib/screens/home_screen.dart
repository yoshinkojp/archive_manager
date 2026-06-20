import 'dart:io';

import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../services/storage_paths.dart';
import 'compress_screen.dart';
import 'extract_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<_SavedEntry> _entries = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    setState(() => _loading = true);
    final entries = <_SavedEntry>[];

    final extractedRoot = await StoragePaths.extractedRoot();
    if (extractedRoot.existsSync()) {
      for (final entity in extractedRoot.listSync()) {
        if (entity is Directory) {
          entries.add(_SavedEntry(
            name: entity.uri.pathSegments.where((s) => s.isNotEmpty).last,
            path: entity.path,
            isDirectory: true,
            kind: '解凍済みフォルダ',
          ));
        }
      }
    }

    final compressedRoot = await StoragePaths.compressedRoot();
    if (compressedRoot.existsSync()) {
      for (final entity in compressedRoot.listSync()) {
        if (entity is File) {
          entries.add(_SavedEntry(
            name: entity.uri.pathSegments.last,
            path: entity.path,
            isDirectory: false,
            kind: '作成したZIP',
          ));
        }
      }
    }

    entries.sort((a, b) => b.path.compareTo(a.path));

    if (!mounted) return;
    setState(() {
      _entries = entries;
      _loading = false;
    });
  }

  Future<void> _delete(_SavedEntry entry) async {
    try {
      if (entry.isDirectory) {
        await Directory(entry.path).delete(recursive: true);
      } else {
        await File(entry.path).delete();
      }
      await _reload();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('削除に失敗しました: $e')),
      );
    }
  }

  Future<void> _share(_SavedEntry entry) async {
    if (entry.isDirectory) {
      // フォルダはそのまま共有できないので、中の最初のファイルを案として共有する。
      final dir = Directory(entry.path);
      final files = dir.listSync(recursive: true).whereType<File>().toList();
      if (files.isEmpty) return;
      await SharePlus.instance.share(
        ShareParams(files: files.map((f) => XFile(f.path)).toList()),
      );
    } else {
      await SharePlus.instance.share(
        ShareParams(files: [XFile(entry.path)]),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('アーカイブマネージャー')),
      body: RefreshIndicator(
        onRefresh: _reload,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              children: [
                Expanded(
                  child: _ActionCard(
                    icon: Icons.unarchive,
                    label: 'ZIP / RAR を\n解凍する',
                    color: Colors.indigo,
                    onTap: () async {
                      await Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const ExtractScreen()),
                      );
                      _reload();
                    },
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _ActionCard(
                    icon: Icons.archive,
                    label: 'ファイルを\nZIPに圧縮',
                    color: Colors.teal,
                    onTap: () async {
                      await Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const CompressScreen()),
                      );
                      _reload();
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Text(
              '保存済みのファイル',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            if (_loading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 32),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_entries.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 32),
                child: Center(child: Text('まだファイルがありません')),
              )
            else
              ..._entries.map(
                (entry) => Card(
                  child: ListTile(
                    leading: Icon(
                      entry.isDirectory ? Icons.folder : Icons.folder_zip,
                      color: entry.isDirectory ? Colors.amber[800] : Colors.indigo,
                    ),
                    title: Text(entry.name),
                    subtitle: Text(entry.kind),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.ios_share),
                          onPressed: () => _share(entry),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () => _delete(entry),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SavedEntry {
  final String name;
  final String path;
  final bool isDirectory;
  final String kind;

  _SavedEntry({
    required this.name,
    required this.path,
    required this.isDirectory,
    required this.kind,
  });
}

class _ActionCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ActionCard({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      color: color.withValues(alpha: 0.1),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 8),
          child: Column(
            children: [
              Icon(icon, size: 40, color: color),
              const SizedBox(height: 12),
              Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(fontWeight: FontWeight.bold, color: color),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
