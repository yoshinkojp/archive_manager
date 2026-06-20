import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:rar/rar.dart';

import 'archive_models.dart';

/// ZIP / RAR / TAR / TAR.GZ の解凍・圧縮をまとめて行うサービスクラス。
///
/// UI 層（画面）はこのクラスのメソッドだけを呼べばよく、
/// 形式ごとの細かい違い（パスワードの扱い方やライブラリの違いなど）は
/// すべてこの中に閉じ込めてあります。
class ArchiveService {
  /// ファイル名の拡張子からアーカイブの種類を判定する。
  static ArchiveFormat detectFormat(String path) {
    final lower = path.toLowerCase();
    if (lower.endsWith('.tar.gz') || lower.endsWith('.tgz')) {
      return ArchiveFormat.targz;
    }
    if (lower.endsWith('.zip') || lower.endsWith('.cbz')) {
      return ArchiveFormat.zip;
    }
    if (lower.endsWith('.tar')) {
      return ArchiveFormat.tar;
    }
    if (lower.endsWith('.gz')) {
      return ArchiveFormat.gzip;
    }
    if (lower.endsWith('.rar') || lower.endsWith('.cbr')) {
      return ArchiveFormat.rar;
    }
    return ArchiveFormat.unsupported;
  }

  /// アプリ内で扱える拡張子の一覧（ファイル選択ダイアログのフィルタ用）。
  static const List<String> supportedExtractExtensions = [
    'zip',
    'rar',
    'tar',
    'gz',
    'tgz',
    'cbz',
    'cbr',
  ];

  /// 指定したアーカイブファイルを [destinationDir] に解凍する。
  ///
  /// パスワード付きアーカイブの場合は [password] を渡す。
  /// パスワードが必要なのに渡されていない・間違っている場合は
  /// [ArchivePasswordException] を投げる。
  static Future<ArchiveOperationResult> extract({
    required String archivePath,
    required String destinationDir,
    String? password,
  }) async {
    final format = detectFormat(archivePath);
    try {
      switch (format) {
        case ArchiveFormat.zip:
          return await _extractZip(archivePath, destinationDir, password);
        case ArchiveFormat.tar:
          return await _extractTar(archivePath, destinationDir);
        case ArchiveFormat.targz:
          return await _extractTarGz(archivePath, destinationDir);
        case ArchiveFormat.gzip:
          return await _extractGzip(archivePath, destinationDir);
        case ArchiveFormat.rar:
          return await _extractRar(archivePath, destinationDir, password);
        case ArchiveFormat.unsupported:
          throw UnsupportedArchiveException(
            '対応していないファイル形式です（ZIP / RAR / TAR / TAR.GZ のみ対応しています）。',
          );
      }
    } on ArchivePasswordException {
      rethrow;
    } on UnsupportedArchiveException {
      rethrow;
    } catch (e) {
      return ArchiveOperationResult.error('解凍に失敗しました: $e');
    }
  }

  static Future<ArchiveOperationResult> _extractZip(
    String archivePath,
    String destinationDir,
    String? password,
  ) async {
    final bytes = await File(archivePath).readAsBytes();
    Archive archive;
    try {
      archive = ZipDecoder().decodeBytes(bytes, password: password);
    } catch (e) {
      // archive パッケージはパスワード違い/不足のときも様々な例外を投げるため、
      // ここでまとめて「パスワードの問題」として扱う。
      throw ArchivePasswordException(
        password == null
            ? 'このZIPファイルはパスワードで保護されています。パスワードを入力してください。'
            : 'パスワードが正しくないようです。もう一度確認してください。',
      );
    }
    await extractArchiveToDisk(archive, destinationDir);
    final files = archive.files.where((f) => f.isFile).map((f) => f.name).toList();
    return ArchiveOperationResult.ok(
      outputPath: destinationDir,
      extractedFiles: files,
    );
  }

  static Future<ArchiveOperationResult> _extractTar(
    String archivePath,
    String destinationDir,
  ) async {
    final bytes = await File(archivePath).readAsBytes();
    final archive = TarDecoder().decodeBytes(bytes);
    await extractArchiveToDisk(archive, destinationDir);
    final files = archive.files.where((f) => f.isFile).map((f) => f.name).toList();
    return ArchiveOperationResult.ok(outputPath: destinationDir, extractedFiles: files);
  }

  static Future<ArchiveOperationResult> _extractTarGz(
    String archivePath,
    String destinationDir,
  ) async {
    final gzBytes = await File(archivePath).readAsBytes();
    final tarBytes = GZipDecoder().decodeBytes(gzBytes);
    final archive = TarDecoder().decodeBytes(tarBytes);
    await extractArchiveToDisk(archive, destinationDir);
    final files = archive.files.where((f) => f.isFile).map((f) => f.name).toList();
    return ArchiveOperationResult.ok(outputPath: destinationDir, extractedFiles: files);
  }

  /// 単独の .gz ファイル（tar が中に入っていない、1ファイルだけ圧縮されたもの）。
  static Future<ArchiveOperationResult> _extractGzip(
    String archivePath,
    String destinationDir,
  ) async {
    final gzBytes = await File(archivePath).readAsBytes();
    final outBytes = GZipDecoder().decodeBytes(gzBytes);
    final outName = archivePath.split(Platform.pathSeparator).last.replaceAll(
          RegExp(r'\.gz$', caseSensitive: false),
          '',
        );
    final outDir = Directory(destinationDir);
    if (!outDir.existsSync()) outDir.createSync(recursive: true);
    final outFile = File('$destinationDir${Platform.pathSeparator}$outName');
    await outFile.writeAsBytes(outBytes);
    return ArchiveOperationResult.ok(
      outputPath: destinationDir,
      extractedFiles: [outName],
    );
  }

  static Future<ArchiveOperationResult> _extractRar(
    String archivePath,
    String destinationDir,
    String? password,
  ) async {
    final outDir = Directory(destinationDir);
    if (!outDir.existsSync()) outDir.createSync(recursive: true);

    final result = await Rar.extractRarFile(
      rarFilePath: archivePath,
      destinationPath: destinationDir,
      password: password,
    );

    final success = result['success'] == true;
    if (!success) {
      final message = (result['message'] ?? '').toString();
      if (message.toLowerCase().contains('password')) {
        throw ArchivePasswordException(
          password == null
              ? 'このRARファイルはパスワードで保護されています。パスワードを入力してください。'
              : 'パスワードが正しくないようです。もう一度確認してください。',
        );
      }
      return ArchiveOperationResult.error('RARの解凍に失敗しました: $message');
    }

    // 解凍後のファイル一覧を実際にディスクから取得する。
    String baseNameOf(FileSystemEntity entity) {
      final segments = entity.uri.pathSegments.where((s) => s.isNotEmpty).toList();
      return segments.isEmpty ? entity.path : segments.last;
    }

    final files = <String>[];
    void walk(Directory d, String prefix) {
      for (final entity in d.listSync()) {
        if (entity is File) {
          files.add('$prefix${baseNameOf(entity)}');
        } else if (entity is Directory) {
          walk(entity, '$prefix${baseNameOf(entity)}/');
        }
      }
    }

    walk(outDir, '');
    return ArchiveOperationResult.ok(outputPath: destinationDir, extractedFiles: files);
  }

  /// 複数のファイルを1つのZIPファイルにまとめる（圧縮する）。
  ///
  /// [password] を指定すると、パスワード保護されたZIPを作成する
  /// （AES暗号化。Windows標準解凍ツールや7-Zip等で開ける一般的な形式）。
  static Future<ArchiveOperationResult> compressToZip({
    required List<String> filePaths,
    required String outputZipPath,
    String? password,
  }) async {
    try {
      final outFile = File(outputZipPath);
      if (outFile.existsSync()) {
        await outFile.delete();
      }
      final parentDir = outFile.parent;
      if (!parentDir.existsSync()) {
        parentDir.createSync(recursive: true);
      }

      final encoder = ZipFileEncoder(
        password: (password != null && password.isNotEmpty) ? password : null,
      );
      encoder.create(outputZipPath);
      for (final path in filePaths) {
        final file = File(path);
        if (await file.exists()) {
          await encoder.addFile(file);
        }
      }
      await encoder.close();

      return ArchiveOperationResult.ok(
        outputPath: outputZipPath,
        extractedFiles: filePaths,
      );
    } catch (e) {
      return ArchiveOperationResult.error('圧縮に失敗しました: $e');
    }
  }
}
