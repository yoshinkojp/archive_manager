// このテストは ZIP / TAR / TAR.GZ の圧縮・解凍ロジックを検証します。
// （RARの解凍はiOS/Android/macOSのネイティブコードを呼び出すため、
//  実機・シミュレーターでの動作確認が必要です。`flutter test` では検証できません。）
//
// 実行方法:
//   flutter test

import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:archive_manager/services/archive_models.dart';
import 'package:archive_manager/services/archive_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory tempDir;

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('archive_manager_test_');
  });

  tearDown(() {
    if (tempDir.existsSync()) {
      tempDir.deleteSync(recursive: true);
    }
  });

  test('detectFormat: 拡張子からアーカイブ形式を正しく判定できる', () {
    expect(ArchiveService.detectFormat('foo.zip'), ArchiveFormat.zip);
    expect(ArchiveService.detectFormat('foo.ZIP'), ArchiveFormat.zip);
    expect(ArchiveService.detectFormat('foo.tar.gz'), ArchiveFormat.targz);
    expect(ArchiveService.detectFormat('foo.tgz'), ArchiveFormat.targz);
    expect(ArchiveService.detectFormat('foo.tar'), ArchiveFormat.tar);
    expect(ArchiveService.detectFormat('foo.gz'), ArchiveFormat.gzip);
    expect(ArchiveService.detectFormat('foo.rar'), ArchiveFormat.rar);
    expect(ArchiveService.detectFormat('foo.exe'), ArchiveFormat.unsupported);
  });

  test('ZIP: パスワードなしで圧縮・解凍ができ、内容が一致する', () async {
    final srcFile = File(p.join(tempDir.path, 'hello.txt'));
    await srcFile.writeAsString('こんにちは、アーカイブマネージャー！');

    final zipPath = p.join(tempDir.path, 'out.zip');
    final compressResult = await ArchiveService.compressToZip(
      filePaths: [srcFile.path],
      outputZipPath: zipPath,
    );
    expect(compressResult.success, isTrue);
    expect(File(zipPath).existsSync(), isTrue);

    final extractDir = p.join(tempDir.path, 'extracted');
    final extractResult = await ArchiveService.extract(
      archivePath: zipPath,
      destinationDir: extractDir,
    );
    expect(extractResult.success, isTrue);
    final extractedText =
        await File(p.join(extractDir, 'hello.txt')).readAsString();
    expect(extractedText, 'こんにちは、アーカイブマネージャー！');
  });

  test('ZIP: パスワード付きで圧縮・解凍ができる', () async {
    final srcFile = File(p.join(tempDir.path, 'secret.txt'));
    await srcFile.writeAsString('これは秘密のメモです');

    final zipPath = p.join(tempDir.path, 'secret.zip');
    await ArchiveService.compressToZip(
      filePaths: [srcFile.path],
      outputZipPath: zipPath,
      password: 'sesame123',
    );

    // 正しいパスワードなら解凍できる
    final okDir = p.join(tempDir.path, 'ok');
    final okResult = await ArchiveService.extract(
      archivePath: zipPath,
      destinationDir: okDir,
      password: 'sesame123',
    );
    expect(okResult.success, isTrue);

    // パスワードを渡さない場合は ArchivePasswordException が発生する
    final badDir = p.join(tempDir.path, 'bad');
    await expectLater(
      ArchiveService.extract(archivePath: zipPath, destinationDir: badDir),
      throwsA(isA<ArchivePasswordException>()),
    );
  });

  test('TAR.GZ: 解凍ができる(作成はarchiveパッケージで直接行う)', () async {
    final srcFile = File(p.join(tempDir.path, 'data.txt'));
    await srcFile.writeAsString('TAR.GZ test data');

    // archive パッケージを使って手動で .tar.gz を作成する
    // (ArchiveServiceのユーザー向け圧縮機能はZIPのみのため)。
    final tarPath = p.join(tempDir.path, 'out.tar');
    final tarEncoder = TarFileEncoder();
    tarEncoder.create(tarPath);
    await tarEncoder.addFile(srcFile);
    await tarEncoder.close();

    final tarBytes = await File(tarPath).readAsBytes();
    final gzBytes = GZipEncoder().encode(tarBytes);
    final tarGzPath = p.join(tempDir.path, 'out.tar.gz');
    await File(tarGzPath).writeAsBytes(gzBytes);

    final extractDir = p.join(tempDir.path, 'extracted_targz');
    final result = await ArchiveService.extract(
      archivePath: tarGzPath,
      destinationDir: extractDir,
    );

    expect(result.success, isTrue);
    final extractedText =
        await File(p.join(extractDir, 'data.txt')).readAsString();
    expect(extractedText, 'TAR.GZ test data');
  });
}
