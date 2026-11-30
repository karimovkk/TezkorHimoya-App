import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/features/scanner/logic/scan_files.dart';
import 'package:tezkor_himoya_app/features/scanner/logic/scan_names.dart';

void main() {
  late Directory tmp;
  late Future<Directory> Function() original;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('scan_files_test');
    original = ScanFiles.tempDirectory;
    ScanFiles.tempDirectory = () async => tmp;
  });
  tearDown(() async {
    ScanFiles.tempDirectory = original;
    if (await tmp.exists()) await tmp.delete(recursive: true);
  });

  Future<File> file(String rel) async {
    final f = File('${tmp.path}/$rel');
    await f.parent.create(recursive: true);
    await f.writeAsString('x');
    return f;
  }

  test('discardPages deletes only scanner pages in the temp folder, and the emptied folder', () async {
    final a = await file('scan_pages/u1/page_01.jpg');
    final b = await file('scan_pages/u1/page_02.jpg');
    final c = await file('scan_pages/u2/page_01.jpg');
    final other = await file('downloads/x/passport.pdf');
    final outside = File('${Directory.systemTemp.path}/not_ours_${DateTime.now().microsecondsSinceEpoch}.jpg');
    await outside.writeAsString('keep');
    addTearDown(() async {
      if (await outside.exists()) await outside.delete();
    });
    await const ScanFiles().discardPages([a.path, b.path, other.path, outside.path, '/nope/page.jpg']);
    expect(a.existsSync() || b.existsSync(), isFalse);
    expect(Directory('${tmp.path}/scan_pages/u1').existsSync(), isFalse, reason: 'emptied folder removed');
    expect(c.existsSync(), isTrue, reason: 'not asked');
    expect(other.existsSync(), isTrue, reason: 'not a scanner page');
    expect(outside.existsSync(), isTrue, reason: 'outside the temp folder');
  });

  test('sweepStale removes old scan folders (pages, previews, feature-2 PDFs) but keeps the ones in use', () async {
    final used = await file('scan_pages/live/page_01.jpg');
    await file('scan_pages/old/page_01.jpg');
    await file('scan_preview/p1/Skan.pdf');
    await file('doc_scans/d1/scan.pdf');
    final other = await file('doc_viewer/abc.pdf');
    await const ScanFiles().sweepStale(keep: {used.path}, now: DateTime.now().add(const Duration(hours: 7)));
    expect(used.existsSync(), isTrue);
    expect(Directory('${tmp.path}/scan_pages/old').existsSync(), isFalse);
    expect(Directory('${tmp.path}/scan_preview/p1').existsSync(), isFalse);
    expect(Directory('${tmp.path}/doc_scans/d1').existsSync(), isFalse);
    expect(other.existsSync(), isTrue, reason: 'other temp folders are not ours to sweep');

    // Yangi papkalar (6 soatdan yosh) — tegilmaydi.
    final fresh = await file('scan_pages/fresh/page_01.jpg');
    await const ScanFiles().sweepStale();
    expect(fresh.existsSync(), isTrue);
  });

  test('preview folders: created under scan_preview, dropped only there', () async {
    final dir = await const ScanFiles().newPreviewDir();
    expect(dir.path.startsWith('${tmp.path}/scan_preview/'), isTrue);
    await File('${dir.path}/a.pdf').writeAsString('%PDF');
    await const ScanFiles().dropPreviewDir(dir);
    expect(dir.existsSync(), isFalse);
    final notPreview = await Directory('${tmp.path}/downloads/keep').create(recursive: true);
    await const ScanFiles().dropPreviewDir(notPreview);
    expect(notPreview.existsSync(), isTrue);
  });

  test('file names: readable, any script, no path or control characters, ":" becomes "-"', () {
    expect(ScanNames.fileName('Skan 21.11.2026 17:30'), 'Skan 21.11.2026 17-30.pdf');
    expect(ScanNames.fileName('Ijara shartnomasi — Ўзбекча Öğ ʼ'), 'Ijara shartnomasi — Ўзбекча Öğ ʼ.pdf');
    expect(ScanNames.fileName('../../etc/passwd'), '_.._etc_passwd.pdf');
    expect(ScanNames.fileName('  ..  '), 'Scan.pdf');
    expect(ScanNames.fileName('a\u0000b\nc'), 'a_b c.pdf');
    expect(ScanNames.clean('  a   b  '), 'a b');
    expect(ScanNames.clean('x' * 100).length, ScanNames.maxLength);
  });
}
