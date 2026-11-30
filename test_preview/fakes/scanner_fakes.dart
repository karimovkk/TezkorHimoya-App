import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:tezkor_himoya_app/core/doc_requests/doc_scanner.dart';
import 'package:tezkor_himoya_app/core/scanner/scan_job.dart';
import 'package:tezkor_himoya_app/core/session/app_user.dart';
import 'package:tezkor_himoya_app/core/session/role_policy.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/scanner/saved_scan.dart';
import 'package:tezkor_himoya_app/features/scanner/data/scan_pdf_writer.dart';
import 'package:tezkor_himoya_app/core/scanner/scans_store.dart';
import 'package:tezkor_himoya_app/features/scanner/logic/scan_files.dart';
import 'package:tezkor_himoya_app/features/scanner/logic/scan_services.dart';
import 'package:tezkor_himoya_app/features/scanner/data/scan_pdf_options.dart';

/// "Bugun" — ko'rinishlar va testlarda bir xil.
final scanPreviewNow = DateTime(2026, 11, 21, 17, 30);

class ScanFakeSession extends SessionController {
  ScanFakeSession([this.role = 'client']);

  final String role;

  @override
  SessionState build() => SessionState(
    status: AuthStatus.signedIn,
    user: AppUser.fromJson({'id': 'u-scan', 'role': role, 'name': 'Aziz Karimov', 'phone': '+998901234567'}),
    policy: const RolePolicyState.off(),
  );
}

/// Skaner soxtasi: navbatdagi javoblar ([replies] — [DocScanPages], null yoki
/// [DocScanException]); [captureFirst] — javobdan oldin `captured` chaqiriladi.
class FakeDocScanner implements DocScanner {
  FakeDocScanner({this.available = true, this.gallery = false, List<Object?>? replies, this.captureFirst = true})
    : replies = replies ?? [];

  bool available;
  bool gallery;
  bool captureFirst;
  final List<Object?> replies;
  final calls = <({String method, int maxPages})>[];
  final imported = <List<String>>[];
  int settingsOpened = 0;

  /// Javobni ushlab turish (yozilayotgan varaqlar skeleti uchun).
  Completer<void>? hold;

  @override
  bool get galleryImport => gallery;

  @override
  Future<bool> isAvailable() async => available;

  Future<Object?> _next() async {
    final h = hold;
    if (h != null) await h.future;
    final r = replies.isEmpty ? null : replies.removeAt(0);
    if (r is DocScanException) throw r;
    return r;
  }

  @override
  Future<DocScanResult?> scan({int maxPages = 20, double quality = 0.7}) async {
    calls.add((method: 'scan', maxPages: maxPages));
    final r = await _next();
    return r is DocScanResult ? r : null;
  }

  @override
  Future<DocScanPages?> scanPages({
    int maxPages = 30,
    double quality = 0.8,
    int maxSide = 2500,
    void Function(int pages, int total)? onCaptured,
  }) async {
    calls.add((method: 'scanPages', maxPages: maxPages));
    final peek = replies.isEmpty ? null : replies.first;
    if (captureFirst && peek is DocScanPages) onCaptured?.call(peek.pages.length, peek.total);
    final r = await _next();
    return r is DocScanPages ? r : null;
  }

  @override
  Future<DocScanPages> importImages(
    List<String> paths, {
    int maxPages = 30,
    double quality = 0.8,
    int maxSide = 2500,
  }) async {
    calls.add((method: 'importImages', maxPages: maxPages));
    imported.add(paths);
    final r = await _next();
    if (r is DocScanPages) return r;
    throw const DocScanException('import');
  }

  @override
  Future<bool> openSettings() async {
    settingsOpened++;
    return true;
  }
}

/// Diskka tegmaydigan "Skanerlarim" ombori.
class MemScansStore implements ScansStore {
  MemScansStore([List<SavedScan>? items]) : items = List.of(items ?? const []);

  final List<SavedScan> items;
  bool fail = false;
  bool failCreate = false;
  bool failRename = false;
  bool failDelete = false;
  bool missingPdf = false;
  final created = <({String name, int pages})>[];
  final renamed = <({String id, String name})>[];
  final deleted = <String>[];
  int _n = 0;

  @override
  Future<List<SavedScan>> list(String userId) async {
    if (fail) throw const FileSystemException('read failed');
    return List.of(items);
  }

  @override
  Future<SavedScan> create(
    String userId, {
    required String name,
    required int pages,
    required Future<int> Function(String path) writePdf,
    Uint8List? thumbnail,
  }) async {
    if (failCreate) throw const FileSystemException('disk full');
    final bytes = await writePdf('/fake/scans/new-${_n++}.pdf');
    final scan = SavedScan(
      id: '20261121-173000-${(_n).toRadixString(16).padLeft(4, '0')}',
      name: name,
      pages: pages,
      bytes: bytes,
      createdAt: scanPreviewNow.toUtc(),
    );
    created.add((name: name, pages: pages));
    items.insert(0, scan);
    return scan;
  }

  @override
  Future<SavedScan> rename(String userId, String id, String name) async {
    if (failRename) throw const FileSystemException('rename failed');
    renamed.add((id: id, name: name));
    final i = items.indexWhere((s) => s.id == id);
    final next = items[i].copyWith(name: name);
    items[i] = next;
    return next;
  }

  @override
  Future<void> delete(String userId, String id) async {
    if (failDelete) throw const FileSystemException('delete failed');
    deleted.add(id);
    items.removeWhere((s) => s.id == id);
  }

  @override
  Future<File?> pdfOf(String userId, String id) async => missingPdf ? null : File('/fake/scans/$id.pdf');
}

/// Fayl amallari soxtasi: ko'rish va ulashish chaqiruvlari yoziladi, disk tegilmaydi.
class FakeScanFiles extends ScanFiles {
  FakeScanFiles({this.ok = true});

  bool ok;
  final viewed = <({String path, String title, String fileName})>[];
  final shared = <({String path, String fileName})>[];
  final discarded = <String>[];
  int previewDirs = 0;
  int dropped = 0;

  @override
  Future<bool> view(String path, {required String title, required String fileName}) async {
    viewed.add((path: path, title: title, fileName: fileName));
    return ok;
  }

  @override
  Future<bool> share(String path, {required String fileName}) async {
    shared.add((path: path, fileName: fileName));
    return ok;
  }

  @override
  Future<Directory> newPreviewDir() async => Directory('/fake/preview/${previewDirs++}');

  @override
  Future<void> dropPreviewDir(Directory dir) async => dropped++;

  @override
  Future<void> discardPages(Iterable<String> paths) async => discarded.addAll(paths);

  @override
  Future<void> sweepStale({Set<String> keep = const {}, DateTime? now}) async {}
}

/// PDF yig'uvchi soxtasi: faylga yozmaydi, hajmni sahifalardan hisoblaydi.
class FakeScanPdfBuilder extends ScanPdfBuilder {
  FakeScanPdfBuilder({this.fail = false});

  bool fail;
  final builds = <({List<ScanPdfPage> pages, String outPath, String title})>[];

  /// Oxirgi yozuvning sozlamalari (2026-11-24).
  ScanPdfOptions? lastOptions;

  @override
  Future<int> build({
    required List<ScanPdfPage> pages,
    required String outPath,
    required String title,
    ScanPdfOptions options = const ScanPdfOptions(),
  }) async {
    builds.add((pages: pages, outPath: outPath, title: title));
    lastOptions = options;
    if (fail) throw const ScanPdfException(-1);
    return 1024 + pages.length * 420 * 1024;
  }
}

class FakeScanThumbnailer extends ScanThumbnailer {
  const FakeScanThumbnailer();

  @override
  Future<Uint8List?> render(ScanPdfPage page) async => null;
}

class FakeScanGallery extends ScanGallery {
  FakeScanGallery([this.picks = const []]);

  List<String> picks;
  final discardedPicks = <List<String>>[];

  @override
  Future<List<String>> pick() async => picks;

  @override
  Future<void> discard(List<String> paths) async => discardedPicks.add(paths);
}

/// Sahifa namunasi (rasm fayli bo'lmasa ham — ko'rinishda belgi chiqadi).
DocScanPage scanPage(
  int i, {
  int width = 1700,
  int height = 2400,
  String dir = '/fake/scan_pages/a',
  DocScanPage? original,
}) => DocScanPage(
  path: '$dir/page_${i.toString().padLeft(2, '0')}.jpg',
  width: width,
  height: height,
  bytes: 380 * 1024 + i * 9000,
  original: original,
);

DocScanPages scanPages(int n, {int start = 1, String dir = '/fake/scan_pages/a', int? total}) => DocScanPages(
  pages: [for (var i = start; i < start + n; i++) scanPage(i, dir: dir)],
  total: total ?? n,
);

/// "Skanerlarim" namunasi: bugun (2), kecha (1), o'tgan hafta (1).
List<SavedScan> scanSamples({String? thumbDir}) => [
  SavedScan(
    id: '20261121-121500-a1b2',
    name: 'Pasport nusxasi',
    pages: 2,
    bytes: 1820000,
    createdAt: DateTime(2026, 11, 21, 17, 15).toUtc(),
    thumbPath: thumbDir == null ? null : '$thumbDir/thumb_1.png',
  ),
  SavedScan(
    id: '20261121-084000-c3d4',
    name: 'Ijara shartnomasi — 2026-yil noyabr',
    pages: 6,
    bytes: 4700000,
    createdAt: DateTime(2026, 11, 21, 13, 40).toUtc(),
    thumbPath: thumbDir == null ? null : '$thumbDir/thumb_2.png',
  ),
  SavedScan(
    id: '20261120-061000-e5f6',
    name: '',
    pages: 1,
    bytes: 640000,
    createdAt: DateTime(2026, 11, 20, 11, 10).toUtc(),
    thumbPath: thumbDir == null ? null : '$thumbDir/thumb_3.png',
  ),
  SavedScan(
    id: '20261114-120000-0a0b',
    name: 'Mehnat daftarchasi',
    pages: 12,
    bytes: 9300000,
    createdAt: DateTime(2026, 11, 14, 17, 0).toUtc(),
  ),
];

/// Hamma soxtalar. [role] null — sessiya almashtirilmaydi (chaqiruvchining
/// o'zi beradi); [available] null — mavjudlik skaner soxtasidan o'qiladi.
List<Override> scannerOverrides({
  FakeDocScanner? scanner,
  MemScansStore? store,
  FakeScanFiles? files,
  FakeScanPdfBuilder? builder,
  FakeScanGallery? gallery,
  String? role = 'client',
  bool? available = true,
}) => [
  if (role != null) sessionProvider.overrideWith(() => ScanFakeSession(role)),
  docScannerProvider.overrideWithValue(scanner ?? FakeDocScanner()),
  if (available != null) scannerAvailableProvider.overrideWith((ref) async => available),
  scansStoreProvider.overrideWithValue(store ?? MemScansStore()),
  scanFilesProvider.overrideWithValue(files ?? FakeScanFiles()),
  scanPdfBuilderProvider.overrideWithValue(builder ?? FakeScanPdfBuilder()),
  scanThumbnailerProvider.overrideWithValue(const FakeScanThumbnailer()),
  scanGalleryProvider.overrideWithValue(gallery ?? FakeScanGallery()),
];

/// Ish: [pages] tayyor (yoki [hold] gacha kutadi — skelet).
ScanJob scanJob(DocScanPages? pages, {int? expected, Future<void>? hold}) => ScanJob(
  expected: expected ?? pages?.pages.length ?? 0,
  result: hold == null ? Future.value(pages) : hold.then((_) => pages),
);

// ── Ko'rinish uchun "haqiqiy" sahifa rasmlari (dart:ui bilan chiziladi) ──

/// Hujjatga o'xshash sahifalar: ariza (tik), pasport sahifasi (yotiq), chek
/// (ingichka), jadval (tik) — PNG fayllar [dir] da. Fayl yo'llari qaytadi.
Future<List<DocScanPage>> writeScanSamplePages(Directory dir) async {
  await dir.create(recursive: true);
  final out = <DocScanPage>[];
  final specs = [(1240, 1754, 0), (1754, 1240, 1), (720, 1900, 2), (1240, 1754, 3), (1240, 1754, 4)];
  for (var i = 0; i < specs.length; i++) {
    final (w, h, kind) = specs[i];
    final bytes = await _drawPage(w, h, kind);
    final f = File('${dir.path}/page_${(i + 1).toString().padLeft(2, '0')}.png');
    await f.writeAsBytes(bytes);
    out.add(DocScanPage(path: f.path, width: w, height: h, bytes: 300 * 1024 + i * 37000));
  }
  return out;
}

/// "Skanerlarim" eskizlari (oq A4 varaqda sahifa rasmi).
Future<void> writeScanSampleThumbs(Directory dir) async {
  await dir.create(recursive: true);
  for (var i = 1; i <= 3; i++) {
    final bytes = await _drawPage(240, 340, i == 2 ? 4 : (i == 1 ? 1 : 0), thumb: true);
    await File('${dir.path}/thumb_$i.png').writeAsBytes(bytes);
  }
}

Future<Uint8List> _drawPage(int w, int h, int kind, {bool thumb = false}) async {
  final recorder = ui.PictureRecorder();
  final c = ui.Canvas(recorder);
  final paper = ui.Paint()..color = const ui.Color(0xFFFDFDFB);
  c.drawRect(ui.Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()), paper);
  final ink = ui.Paint()..color = const ui.Color(0xFF2B2D33);
  final soft = ui.Paint()..color = const ui.Color(0xFF9EA2AA);
  final blue = ui.Paint()
    ..color = const ui.Color(0xCC1F4FD6)
    ..style = ui.PaintingStyle.stroke
    ..strokeWidth = w / 160;
  final rnd = math.Random(kind * 7 + w);
  final m = w * 0.1;
  double y = h * 0.08;
  void line(double width, ui.Paint p, {double hgt = 0.011}) {
    c.drawRRect(ui.RRect.fromRectAndRadius(ui.Rect.fromLTWH(m, y, width, h * hgt), ui.Radius.circular(h * 0.004)), p);
    y += h * hgt * 2.1;
  }

  switch (kind) {
    case 1: // Pasport sahifasi (yotiq): surat, qatorlar, MRZ.
      c.drawRect(ui.Rect.fromLTWH(0, 0, w.toDouble(), h * 0.16), ui.Paint()..color = const ui.Color(0xFFE6ECF7));
      c.drawRect(ui.Rect.fromLTWH(m, h * 0.24, w * 0.24, h * 0.42), ui.Paint()..color = const ui.Color(0xFFB9C2D0));
      y = h * 0.26;
      for (var i = 0; i < 6; i++) {
        c.drawRect(ui.Rect.fromLTWH(w * 0.42, y, w * (0.25 + rnd.nextDouble() * 0.25), h * 0.03), soft);
        y += h * 0.07;
      }
      for (var r = 0; r < 2; r++) {
        c.drawRect(ui.Rect.fromLTWH(m, h * (0.78 + r * 0.08), w * 0.8, h * 0.04), ink);
      }
    case 2: // Chek: ingichka, qatorlar va jami.
      y = h * 0.05;
      line(w * 0.5, ink, hgt: 0.018);
      for (var i = 0; i < 18; i++) {
        c.drawRect(ui.Rect.fromLTWH(m, y, w * (0.35 + rnd.nextDouble() * 0.2), h * 0.008), soft);
        c.drawRect(ui.Rect.fromLTWH(w * 0.72, y, w * 0.18, h * 0.008), soft);
        y += h * 0.03;
      }
      y += h * 0.02;
      line(w * 0.8, ink, hgt: 0.014);
    case 3: // Jadval.
      line(w * 0.45, ink, hgt: 0.016);
      y += h * 0.02;
      final grid = ui.Paint()
        ..color = const ui.Color(0xFF6B7078)
        ..style = ui.PaintingStyle.stroke
        ..strokeWidth = math.max(1, w / 600);
      for (var r = 0; r < 12; r++) {
        c.drawRect(ui.Rect.fromLTWH(m, y + r * h * 0.04, w - 2 * m, h * 0.04), grid);
      }
      for (final x in [0.35, 0.6, 0.8]) {
        c.drawLine(ui.Offset(m + (w - 2 * m) * x, y), ui.Offset(m + (w - 2 * m) * x, y + 12 * h * 0.04), grid);
      }
    default: // Ariza: sarlavha, matn, imzo va ko'k muhr.
      c.drawRect(ui.Rect.fromLTWH(w * 0.55, y, w * 0.35, h * 0.012), soft);
      y += h * 0.025;
      c.drawRect(ui.Rect.fromLTWH(w * 0.55, y, w * 0.3, h * 0.012), soft);
      y = h * 0.2;
      c.drawRRect(
        ui.RRect.fromRectAndRadius(ui.Rect.fromLTWH(w * 0.38, y, w * 0.24, h * 0.02), ui.Radius.circular(4)),
        ink,
      );
      y += h * 0.06;
      for (var p = 0; p < 4; p++) {
        for (var i = 0; i < 5; i++) {
          line(
            (w - 2 * m) * (i == 4 ? 0.55 + rnd.nextDouble() * 0.2 : 0.96 + rnd.nextDouble() * 0.04),
            soft,
            hgt: 0.0105,
          );
        }
        y += h * 0.015;
      }
      c.drawCircle(ui.Offset(w * 0.72, h * 0.84), w * 0.09, blue);
      c.drawCircle(ui.Offset(w * 0.72, h * 0.84), w * 0.065, blue);
      final sig = ui.Path()..moveTo(w * 0.2, h * 0.86);
      for (var i = 1; i <= 6; i++) {
        sig.quadraticBezierTo(
          w * (0.2 + i * 0.035),
          h * (0.82 + (i.isEven ? 0.05 : -0.02)),
          w * (0.22 + i * 0.04),
          h * 0.85,
        );
      }
      c.drawPath(
        sig,
        ui.Paint()
          ..color = const ui.Color(0xFF223A8A)
          ..style = ui.PaintingStyle.stroke
          ..strokeWidth = w / 220,
      );
  }
  final picture = recorder.endRecording();
  final image = await picture.toImage(w, h);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  picture.dispose();
  return data!.buffer.asUint8List();
}
