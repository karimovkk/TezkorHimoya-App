import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:tezkor_himoya_app/features/scanner/data/jpeg_info.dart';
import 'package:tezkor_himoya_app/features/scanner/data/scan_pdf_options.dart';
import 'package:tezkor_himoya_app/features/scanner/data/scan_pdf_writer.dart';
import 'package:tezkor_himoya_app/features/scanner/pdf_tools/data/scan_pdf_reader.dart';

/// [w]×[h] shovqinli rangli JPEG (siqilganda kichrayadi).
Uint8List _jpeg(int w, int h, {int seed = 1}) {
  final image = img.Image(width: w, height: h);
  final rnd = math.Random(seed);
  for (final p in image) {
    p
      ..r = 200 + rnd.nextInt(55)
      ..g = 190 + rnd.nextInt(60)
      ..b = 180 + rnd.nextInt(70);
  }
  img.fillRect(image, x1: 4, y1: 4, x2: w ~/ 2, y2: h ~/ 5, color: img.ColorRgb8(20, 40, 200));
  return img.encodeJpg(image, quality: 92);
}

String _text(File f) => latin1.decode(f.readAsBytesSync());

List<List<double>> _boxes(String pdf) => [
  for (final m in RegExp(r'/MediaBox \[0 0 ([\d.]+) ([\d.]+)\]').allMatches(pdf))
    [double.parse(m.group(1)!), double.parse(m.group(2)!)],
];

/// PDFKit (macOS) bilan tekshiruv: `count:<N> locked:<0|1> unlock:<0|1>`.
/// xcrun yo'q bo'lsa — null (test o'tkazib yuboriladi).
Future<String?> _pdfKit(String path, String password) async {
  if (!Platform.isMacOS) return null;
  final dir = await Directory.systemTemp.createTemp('pdfkit');
  try {
    final script = File('${dir.path}/check.swift');
    await script.writeAsString('''
import Foundation
import PDFKit
let args = CommandLine.arguments
guard let doc = PDFDocument(url: URL(fileURLWithPath: args[1])) else { print("open:0"); exit(0) }
let locked = doc.isLocked
let ok = args.count > 2 && !args[2].isEmpty ? doc.unlock(withPassword: args[2]) : !locked
print("count:\\(doc.pageCount) locked:\\(locked ? 1 : 0) unlock:\\(ok ? 1 : 0)")
if ok, let page = doc.page(at: 0) {
  let b = page.bounds(for: .mediaBox)
  print("box:\\(Int(b.width.rounded()))x\\(Int(b.height.rounded()))")
  print("text:\\(page.string ?? "")")
}
''');
    final ProcessResult r;
    try {
      r = await Process.run('xcrun', ['swift', script.path, path, password]);
    } on ProcessException {
      return null;
    }
    if (r.exitCode != 0) return null;
    return r.stdout as String;
  } finally {
    await dir.delete(recursive: true);
  }
}

void main() {
  late Directory dir;
  final when = DateTime(2026, 11, 24, 10, 30);

  setUp(() async => dir = await Directory.systemTemp.createTemp('pdf_opts'));
  tearDown(() async => dir.delete(recursive: true));

  Future<List<ScanPdfPage>> pages(List<(int, int)> sizes) async => [
    for (var i = 0; i < sizes.length; i++)
      ScanPdfPage(path: (await File('${dir.path}/p$i.jpg').writeAsBytes(_jpeg(sizes[i].$1, sizes[i].$2, seed: i))).path),
  ];

  test('default options keep today\'s layout (A4, no margin, JPEG as is)', () async {
    final list = await pages([(300, 420), (420, 300)]);
    final a = File('${dir.path}/a.pdf');
    final b = File('${dir.path}/b.pdf');
    ScanPdfWriter.write(pages: list, outPath: a.path, title: 'T', created: when);
    ScanPdfWriter.write(pages: list, outPath: b.path, title: 'T', created: when, options: const ScanPdfOptions());
    expect(a.readAsBytesSync(), b.readAsBytesSync());
    final text = _text(a);
    expect(text, startsWith('%PDF-1.4'));
    expect(_boxes(text), [
      [595.28, 841.89],
      [841.89, 595.28],
    ]);
    expect(text, isNot(contains('/Encrypt')));
    expect(text, isNot(contains('/Font')));
  });

  test('Letter and auto page sizes, margins centre the picture', () async {
    final list = await pages([(300, 600)]);
    final letter = File('${dir.path}/l.pdf');
    ScanPdfWriter.write(
      pages: list,
      outPath: letter.path,
      created: when,
      options: const ScanPdfOptions(pageSize: ScanPageSize.letter, marginPt: 36),
    );
    expect(_boxes(_text(letter)), [
      [612, 792],
    ]);
    final box = ScanPdfWriter.layout(300, 600, const ScanPdfOptions(pageSize: ScanPageSize.letter, marginPt: 36));
    expect(box.height, closeTo(792 - 72, 0.01));
    expect(box.x, closeTo((612 - box.width) / 2, 0.01));

    final auto = ScanPdfWriter.layout(300, 600, const ScanPdfOptions(pageSize: ScanPageSize.auto));
    expect(auto.pageHeight, closeTo(ScanPdfWriter.a4Long, 0.01));
    expect(auto.pageWidth / auto.pageHeight, closeTo(0.5, 0.001), reason: 'the page is the picture');
    final wide = ScanPdfWriter.layout(800, 400, const ScanPdfOptions(pageSize: ScanPageSize.auto, marginPt: 10));
    expect(wide.pageWidth, closeTo(ScanPdfWriter.a4Long, 0.01));
    expect(wide.width / wide.height, closeTo(2, 0.001));
  });

  test('page numbers: Helvetica text "k / N" under every picture', () async {
    final list = await pages([(200, 280), (200, 280), (200, 280)]);
    final f = File('${dir.path}/n.pdf');
    ScanPdfWriter.write(
      pages: list,
      outPath: f.path,
      created: when,
      options: const ScanPdfOptions(pageNumbers: true),
    );
    final text = _text(f);
    expect(text, contains('/BaseFont /Helvetica'));
    for (final k in [1, 2, 3]) {
      expect(text, contains('($k / 3) Tj'));
    }
    final box = ScanPdfWriter.layout(200, 280, const ScanPdfOptions(pageNumbers: true));
    expect(box.y, greaterThanOrEqualTo(ScanPdfWriter.numberBand), reason: 'the number never sits on the picture');
    final out = await _pdfKit(f.path, '');
    if (out != null) {
      expect(out, contains('count:3'));
      expect(out, contains('text:1 / 3'));
    }
  });

  test('medium and small quality downscale and recompress; high keeps the JPEG', () async {
    final list = await pages([(2400, 3200)]);
    final sizes = <ScanQuality, int>{};
    for (final q in ScanQuality.values) {
      final f = File('${dir.path}/${q.name}.pdf');
      sizes[q] = ScanPdfWriter.write(
        pages: list,
        outPath: f.path,
        created: when,
        options: ScanPdfOptions(quality: q),
      );
      final back = ScanPdfReader.read(f.readAsBytesSync()).single;
      final info = JpegInfo.parse(back.jpeg)!;
      if (q == ScanQuality.high) {
        expect(back.jpeg, File(list.first.path).readAsBytesSync());
      } else {
        expect(math.max(info.width, info.height), q.maxSide);
      }
    }
    expect(sizes[ScanQuality.small]!, lessThan(sizes[ScanQuality.medium]!));
    expect(sizes[ScanQuality.medium]!, lessThan(sizes[ScanQuality.high]!));
    final est = ScanPdfWriter.recompressedSizes(File(list.first.path).readAsBytesSync())!;
    expect(est[ScanQuality.small]!, lessThan(est[ScanQuality.high]!));
  });

  test('password: AES-128 R4, no plain picture inside, the reader opens it only with the password', () async {
    final list = await pages([(320, 440), (440, 320)]);
    final f = File('${dir.path}/lock.pdf');
    ScanPdfWriter.write(
      pages: list,
      outPath: f.path,
      title: 'Shartnoma',
      created: when,
      options: const ScanPdfOptions(password: 'Tezkor2026', pageNumbers: true),
      random: math.Random(3),
    );
    final bytes = f.readAsBytesSync();
    final text = latin1.decode(bytes);
    expect(text, startsWith('%PDF-1.6'));
    expect(text, contains('/V 4 /R 4'));
    expect(text, contains('/CFM /AESV2'));
    expect(text, isNot(contains('Tezkor2026')), reason: 'the password is never written');
    expect(text, isNot(contains('Shartnoma')));
    final jpeg = File(list.first.path).readAsBytesSync();
    expect(text.contains(latin1.decode(jpeg.sublist(20, 60))), isFalse, reason: 'the picture is encrypted');

    expect(ScanPdfReader.isEncrypted(bytes), isTrue);
    expect(
      () => ScanPdfReader.read(bytes),
      throwsA(isA<PdfReadException>().having((e) => e.problem, 'problem', PdfReadProblem.locked)),
    );
    expect(
      () => ScanPdfReader.read(bytes, password: 'wrong-one'),
      throwsA(isA<PdfReadException>().having((e) => e.problem, 'problem', PdfReadProblem.wrongPassword)),
    );
    final back = ScanPdfReader.read(bytes, password: 'Tezkor2026');
    expect(back.length, 2);
    expect(back.first.jpeg, jpeg);
  });

  test('PDFKit (macOS): wrong password fails, the right one unlocks, page count matches', () async {
    final list = await pages([(320, 440), (440, 320), (300, 300)]);
    final f = File('${dir.path}/kit.pdf');
    ScanPdfWriter.write(
      pages: list,
      outPath: f.path,
      title: 'Ўзбекча nom',
      created: when,
      options: const ScanPdfOptions(password: 'Parol-77', quality: ScanQuality.medium, pageSize: ScanPageSize.letter),
    );
    final wrong = await _pdfKit(f.path, 'parol-77');
    if (wrong == null) {
      markTestSkipped('xcrun / PDFKit is not available');
      return;
    }
    expect(wrong, contains('locked:1'));
    expect(wrong, contains('unlock:0'));
    final right = await _pdfKit(f.path, 'Parol-77');
    expect(right, contains('count:3'));
    expect(right, contains('locked:1'));
    expect(right, contains('unlock:1'));
    expect(right, contains('box:612x792'));

    final plain = File('${dir.path}/plain.pdf');
    ScanPdfWriter.write(pages: list, outPath: plain.path, created: when);
    final open = await _pdfKit(plain.path, '');
    expect(open, contains('count:3'));
    expect(open, contains('locked:0'));
  }, timeout: const Timeout(Duration(minutes: 3)));

  test('turns survive a write and read (the reader gives back the user turns)', () async {
    final base = await pages([(300, 420), (300, 420), (300, 420), (300, 420)]);
    final list = [for (var i = 0; i < 4; i++) ScanPdfPage(path: base[i].path, turns: i)];
    final f = File('${dir.path}/t.pdf');
    ScanPdfWriter.write(pages: list, outPath: f.path, created: when);
    final back = ScanPdfReader.read(f.readAsBytesSync());
    expect([for (final p in back) p.turns], [0, 1, 2, 3]);
    expect(ScanPdfReader.read(f.readAsBytesSync(), only: {1, 3}).map((p) => p.turns), [1, 3]);
    expect(ScanPdfReader.pageCount(f.readAsBytesSync()), 4);
  });

  test('options never print the password', () {
    expect(const ScanPdfOptions(password: 'secret1').toString(), isNot(contains('secret1')));
  });
}
