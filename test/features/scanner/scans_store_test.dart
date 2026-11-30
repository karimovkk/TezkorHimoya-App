import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/recording/recordings_platform.dart';
import 'package:tezkor_himoya_app/core/scanner/saved_scan.dart';
import 'package:tezkor_himoya_app/core/scanner/scans_store.dart';

class _Platform extends RecordingsPlatform {
  _Platform() : super(enabled: true);

  final excluded = <String>[];

  @override
  Future<bool> excludeFromBackup(String path) async {
    excluded.add(path);
    return true;
  }
}

void main() {
  late Directory root;
  late _Platform platform;
  late FileScansStore store;
  var now = DateTime.utc(2026, 11, 21, 12, 30, 5);

  setUp(() async {
    root = await Directory.systemTemp.createTemp('scans_store_test');
    platform = _Platform();
    now = DateTime.utc(2026, 11, 21, 12, 30, 5);
    store = FileScansStore(root: () async => root, platform: platform, now: () => now, random: math.Random(1));
  });
  tearDown(() async {
    if (await root.exists()) await root.delete(recursive: true);
  });

  Future<int> writeFakePdf(String path, {int pages = 2}) async {
    final body =
        '%PDF-1.4\n1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n2 0 obj\n<< /Type /Pages /Count $pages /Kids [] >>\nendobj\n%%EOF\n';
    await File('$path.part').writeAsString(body);
    await File('$path.part').rename(path);
    return File(path).length();
  }

  test('create → list: PDF, sidecar and thumbnail in a per-user folder that is out of backups', () async {
    final thumb = Uint8List.fromList([137, 80, 78, 71]);
    final saved = await store.create(
      'user-1',
      name: '  Pasport nusxasi ',
      pages: 2,
      writePdf: (p) => writeFakePdf(p),
      thumbnail: thumb,
    );
    expect(saved.name, 'Pasport nusxasi');
    expect(saved.pages, 2);
    expect(saved.createdAt, now);
    expect(FileScansStore.idPattern.hasMatch(saved.id), isTrue);
    final folder = Directory('${root.path}/scans/${FileScansStore.folderKey('user-1')}');
    expect(File('${folder.path}/${saved.id}.pdf').existsSync(), isTrue);
    expect(File('${folder.path}/${saved.id}.png').readAsBytesSync(), thumb);
    final side = jsonDecode(File('${folder.path}/${saved.id}.json').readAsStringSync()) as Map;
    expect(side['name'], 'Pasport nusxasi');
    expect(side.containsKey('thumb'), isFalse, reason: 'paths are not written to the sidecar');
    expect(platform.excluded, ['${root.path}/scans']);
    expect(FileScansStore.folderKey('user-1'), isNot(contains('user')), reason: 'the user id is not written as is');

    final list = await store.list('user-1');
    expect(list.single.id, saved.id);
    expect(list.single.thumbPath, '${folder.path}/${saved.id}.png');
    expect(list.single.bytes, await File('${folder.path}/${saved.id}.pdf').length());
    expect(await store.list('user-2'), isEmpty, reason: 'another account never sees it');
    expect(await store.pdfOf('user-2', saved.id), isNull);
    expect((await store.pdfOf('user-1', saved.id))!.path, '${folder.path}/${saved.id}.pdf');
  });

  test('newest first; rename keeps the file; delete removes all three files', () async {
    final a = await store.create('u', name: 'A', pages: 1, writePdf: writeFakePdf);
    now = now.add(const Duration(minutes: 5));
    final b = await store.create('u', name: 'B', pages: 3, writePdf: (p) => writeFakePdf(p, pages: 3));
    expect((await store.list('u')).map((s) => s.name), ['B', 'A']);

    final renamed = await store.rename('u', a.id, '  Yangi nom ');
    expect(renamed.name, 'Yangi nom');
    expect((await store.list('u')).last.name, 'Yangi nom');

    await store.delete('u', b.id);
    final folder = '${root.path}/scans/${FileScansStore.folderKey('u')}';
    expect(File('$folder/${b.id}.pdf').existsSync(), isFalse);
    expect(File('$folder/${b.id}.json').existsSync(), isFalse);
    expect((await store.list('u')).map((s) => s.id), [a.id]);
    expect(() => store.delete('u', '../x'), throwsArgumentError);
    expect(() => store.rename('u', 'nope', 'x'), throwsA(isA<FileSystemException>()));
  });

  test('a failed write leaves nothing behind', () async {
    await expectLater(
      store.create('u', name: 'X', pages: 1, writePdf: (p) async => throw const FileSystemException('disk full')),
      throwsA(isA<FileSystemException>()),
    );
    final folder = Directory('${root.path}/scans/${FileScansStore.folderKey('u')}');
    expect(folder.listSync(), isEmpty);
  });

  test('half-written files are cleaned; a PDF without its sidecar is recovered (pages from the PDF)', () async {
    final folder = Directory('${root.path}/scans/${FileScansStore.folderKey('u')}');
    await folder.create(recursive: true);
    // Ilova PDF yozilgach, yon fayldan oldin yopilgan.
    const orphan = '20261120-101500-abcd';
    await writeFakePdf('${folder.path}/$orphan.pdf', pages: 4);
    await File('${folder.path}/$orphan.png').writeAsBytes([1, 2, 3]);
    // Yarim yozilgan PDF va yon fayl nusxasi.
    await File('${folder.path}/20261120-101600-0001.pdf.part').writeAsString('%PDF-');
    await File('${folder.path}/x.json.tmp').writeAsString('{');
    // Buzilgan yon fayl — PDF egasiz sifatida tiklanadi.
    const broken = '20261119-090000-beef';
    await writeFakePdf('${folder.path}/$broken.pdf', pages: 1);
    await File('${folder.path}/$broken.json').writeAsString('{broken');
    // PDF'siz yon fayl va eskiz — o'chadi.
    await File('${folder.path}/20261118-080000-dead.json').writeAsString(
      jsonEncode(SavedScan(id: '20261118-080000-dead', name: 'x', pages: 1, bytes: 1, createdAt: now).toJson()),
    );
    await File('${folder.path}/20261117-080000-0f0f.png').writeAsBytes([1]);
    // Ilovaniki bo'lmagan PDF nomi — o'chadi.
    await File('${folder.path}/random.pdf').writeAsString('%PDF-1.4');

    final list = await store.list('u');
    expect(list.map((s) => s.id), [orphan, broken]);
    expect(list.first.pages, 4);
    expect(list.first.name, '', reason: 'shown with the default name');
    expect(list.first.createdAt, DateTime.utc(2026, 11, 20, 10, 15));
    expect(list.first.thumbPath, '${folder.path}/$orphan.png');
    final names = folder.listSync().map((e) => e.uri.pathSegments.last).toSet();
    expect(names, {'$orphan.pdf', '$orphan.json', '$orphan.png', '$broken.pdf', '$broken.json'});
  });

  test('SavedScan JSON round trip; missing id or date is rejected', () {
    final s = SavedScan(id: 'a', name: 'N', pages: 3, bytes: 10, createdAt: DateTime.utc(2026, 1, 2, 3, 4, 5));
    final back = SavedScan.fromJson(jsonDecode(jsonEncode(s.toJson())) as Map<String, dynamic>)!;
    expect((back.id, back.name, back.pages, back.bytes, back.createdAt), (s.id, s.name, s.pages, s.bytes, s.createdAt));
    expect(SavedScan.fromJson({'name': 'x', 'created_at': '2026-01-01T00:00:00Z'}), isNull);
    expect(SavedScan.fromJson({'id': 'x'}), isNull);
    expect(SavedScan.fromJson({'id': 'x', 'created_at': '2026-01-01T00:00:00Z', 'pages': '2'})!.pages, 2);
  });
}
