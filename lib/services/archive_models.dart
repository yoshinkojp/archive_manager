/// アーカイブの種類
enum ArchiveFormat {
  zip,
  tar,
  targz,
  gzip,
  rar,
  unsupported,
}

/// パスワードが必要、または間違っている場合に投げる例外
class ArchivePasswordException implements Exception {
  final String message;
  ArchivePasswordException(this.message);
  @override
  String toString() => message;
}

/// 対応していない形式のファイルを渡された場合の例外
class UnsupportedArchiveException implements Exception {
  final String message;
  UnsupportedArchiveException(this.message);
  @override
  String toString() => message;
}

/// 解凍・圧縮の結果
class ArchiveOperationResult {
  final bool success;
  final String? outputPath;
  final List<String> extractedFiles;
  final String? errorMessage;

  ArchiveOperationResult.ok({this.outputPath, this.extractedFiles = const []})
      : success = true,
        errorMessage = null;

  ArchiveOperationResult.error(this.errorMessage)
      : success = false,
        outputPath = null,
        extractedFiles = const [];
}
