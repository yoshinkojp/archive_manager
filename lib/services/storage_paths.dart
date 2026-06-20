import 'dart:io';

import 'package:path_provider/path_provider.dart';

/// アプリが解凍・圧縮したファイルを保存する場所をまとめたヘルパー。
///
/// iOS では「ファイル」アプリの「このiPhone内 > アーカイブマネージャー」からも
/// 同じフォルダを見ることができる（Info.plist の設定が必要。README参照）。
class StoragePaths {
  static Future<Directory> _ensure(String name) async {
    final docDir = await getApplicationDocumentsDirectory();
    final dir = Directory('${docDir.path}${Platform.pathSeparator}ArchiveManager${Platform.pathSeparator}$name');
    if (!dir.existsSync()) {
      dir.createSync(recursive: true);
    }
    return dir;
  }

  /// 解凍したファイルの保存先ルート。
  static Future<Directory> extractedRoot() => _ensure('Extracted');

  /// 圧縮(ZIP作成)したファイルの保存先ルート。
  static Future<Directory> compressedRoot() => _ensure('Compressed');

  /// ファイル名・フォルダ名として安全な文字列に変換する。
  static String sanitize(String name) {
    return name.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
  }
}
