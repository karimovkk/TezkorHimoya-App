// Skaner tahriri (2026-11-24: filtrlar, kesish, matn, JPG) soxtalari —
// `scanner_fakes.dart` ga qo'shimcha (u umumiy, bu yerda yangi qismlar).
import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:image/image.dart' as img;
import 'package:tezkor_himoya_app/core/doc_requests/doc_scanner.dart';
import 'package:tezkor_himoya_app/features/scanner/data/scan_image_ops.dart';
import 'package:tezkor_himoya_app/features/scanner/data/scan_renderer.dart';
import 'package:tezkor_himoya_app/features/scanner/data/scan_text_reader.dart';
import 'package:tezkor_himoya_app/features/scanner/logic/scan_live_preview.dart';
import 'package:tezkor_himoya_app/features/scanner/logic/scan_services.dart';

import 'scanner_fakes.dart';

/// Sahifa tayyorlovchi soxtasi: faylga yozmaydi, natija — `outPath` va
/// manba o'lchami (burilgani almashadi). [hold] — javobni ushlab turadi;
/// [failSources] — shu manbalar uchun xato.
class FakeScanRenderer extends ScanRenderer {
  FakeScanRenderer() : super(inline: true);

  final specs = <ScanRenderSpec>[];
  final failSources = <String>{};
  Completer<void>? hold;

  @override
  Future<DocScanPage> render(ScanRenderSpec spec) async {
    specs.add(spec);
    final h = hold;
    if (h != null) await h.future;
    if (failSources.contains(spec.source)) throw const ScanRenderException('decode');
    final odd = spec.turns.isOdd;
    return DocScanPage(path: spec.outPath, width: odd ? 2400 : 1700, height: odd ? 1700 : 2400, bytes: 300 * 1024);
  }
}

/// Matn o'qish soxtasi.
class FakeScanTextReader extends ScanTextReader {
  FakeScanTextReader({this.on = true, this.text = 'Ijara shartnomasi\nToshkent shahri'})
    : super(ios: true, testEnvironment: false);

  bool on;
  String text;
  Object? error;
  final reads = <({String path, int turns})>[];

  @override
  bool get available => on;

  @override
  Future<String> read(String path, {int turns = 0}) async {
    reads.add((path: path, turns: turns));
    final e = error;
    if (e != null) throw e;
    return text;
  }
}

/// Fayl amallari: [FakeScanFiles] ustiga tahrir papkalari, nusxa va ulashish.
class EditScanFiles extends FakeScanFiles {
  EditScanFiles({super.ok});

  int workDirs = 0;
  int shareDirs = 0;
  final copies = <({String from, String to})>[];
  final sharedImages = <List<String>>[];
  final sharedTexts = <String>[];

  @override
  Future<Directory> newWorkDir() async => Directory('/fake/work/${workDirs++}');

  @override
  Future<Directory> newShareDir() async => Directory('/fake/share/${shareDirs++}');

  @override
  Future<bool> copy(String from, String to) async {
    copies.add((from: from, to: to));
    return ok;
  }

  @override
  Future<bool> shareImages(List<String> paths, {required Directory dir}) async {
    sharedImages.add(paths);
    return ok;
  }

  @override
  Future<bool> shareText(String text) async {
    sharedTexts.add(text);
    return ok;
  }
}

/// Jonli ko'rinish soxtasi: hech narsa o'qimaydi (eskizlar o'rnida taxminiy rasm qoladi).
class NoPreviewEngine extends ScanPreviewEngine {
  NoPreviewEngine() : super(inline: true);

  int loads = 0;

  @override
  Future<Never> load(String path, {int maxSide = ScanPreviewEngine.previewSide}) async {
    loads++;
    throw const FileSystemException('no preview in tests');
  }
}

/// Tahrir soxtalari ([scannerOverrides] bilan birga).
List<Override> scanEditOverrides({FakeScanRenderer? renderer, FakeScanTextReader? reader, ScanPreviewEngine? engine}) =>
    [
      scanRendererProvider.overrideWithValue(renderer ?? FakeScanRenderer()),
      scanTextReaderProvider.overrideWithValue(reader ?? FakeScanTextReader(on: false)),
      scanPreviewEngineProvider.overrideWithValue(engine ?? NoPreviewEngine()),
    ];

/// Haqiqiy diskdagi fayl amallari (ko'rinish uchun): tahrir va ulashish papkalari [root] ichida.
class DiskScanFiles extends EditScanFiles {
  DiskScanFiles(this.root);

  final Directory root;

  @override
  Future<Directory> newWorkDir() async => Directory('${root.path}/work_${workDirs++}')..createSync(recursive: true);

  @override
  Future<Directory> newShareDir() async => Directory('${root.path}/share_${shareDirs++}')..createSync(recursive: true);

  @override
  Future<bool> copy(String from, String to) async {
    await File(from).copy(to);
    return super.copy(from, to);
  }
}

// ── Ko'rinish uchun "telefonda olingan" sahifalar (image paketi bilan) ──

/// Haqiqiy suratga o'xshash sahifalar: sarg'ish qog'oz, notekis yorug'lik va
/// soya, matn, ko'k muhr va imzo. Birinchisi — stol ustida qiya turgan surat
/// (galereyadan: kesilgani, asli va topilgan chetlari), qolganlari — kamera
/// skanlari (chetlari allaqachon kesilgan). JPEG'lar [dir] da.
Future<List<DocScanPage>> writeScanPhotoSamples(Directory dir) async {
  await dir.create(recursive: true);
  final out = <DocScanPage>[];
  // 1) Galereyadagi surat: qiya qog'oz stol ustida.
  const corners = [0.13, 0.1, 0.87, 0.135, 0.93, 0.89, 0.06, 0.915];
  final flat = _lit(_doc(0, 1240, 1754), shadow: true);
  final photo = _onTable(flat, 1500, 2000, corners);
  final photoFile = _jpeg(photo, '${dir.path}/photo_original.jpg');
  final q = [for (var i = 0; i < 8; i++) corners[i] * (i.isEven ? photo.width : photo.height)];
  final size = ScanImageOps.warpSize(q, maxSide: 2500);
  final cropped = ScanImageOps.warp(photo, q, size.width, size.height);
  final croppedFile = _jpeg(cropped, '${dir.path}/photo_cropped.jpg');
  out.add(
    DocScanPage(
      path: croppedFile.path,
      width: cropped.width,
      height: cropped.height,
      bytes: croppedFile.lengthSync(),
      original: DocScanPage(
        path: photoFile.path,
        width: photo.width,
        height: photo.height,
        bytes: photoFile.lengthSync(),
      ),
      corners: corners,
    ),
  );
  // 2–4) Kamera skanlari.
  for (final kind in [1, 2, 3]) {
    final page = _lit(_doc(kind, 1240, 1754), shadow: kind == 1, dim: kind == 3 ? 0.82 : 0.95);
    final f = _jpeg(page, '${dir.path}/camera_$kind.jpg');
    out.add(DocScanPage(path: f.path, width: page.width, height: page.height, bytes: f.lengthSync()));
  }
  return out;
}

File _jpeg(ScanPixels p, String path) {
  final image = img.Image.fromBytes(width: p.width, height: p.height, bytes: p.data.buffer, numChannels: 3);
  return File(path)..writeAsBytesSync(img.encodeJpg(image, quality: 88));
}

/// Tekis hujjat (oq qog'oz).
ScanPixels _doc(int kind, int w, int h) {
  final im = img.Image(width: w, height: h);
  img.fill(im, color: img.ColorRgb8(255, 255, 255));
  final ink = img.ColorRgb8(28, 30, 38);
  final grey = img.ColorRgb8(84, 88, 98);
  final blue = img.ColorRgb8(36, 72, 196);
  var y = 110;
  void line(String s, {img.BitmapFont? font, int x = 96, img.Color? color}) {
    img.drawString(im, s, font: font ?? img.arial24, x: x, y: y, color: color ?? ink);
    y += font == img.arial48 ? 70 : 42;
  }

  const body = [
    'Ushbu shartnoma ijaraga beruvchi va ijarachi o\'rtasida',
    'quyidagilar haqida tuzildi. Ijaraga beruvchi turar joyni',
    'vaqtincha foydalanish uchun beradi, ijarachi esa har oy',
    'kelishilgan haqni o\'z vaqtida to\'laydi.',
    '',
    '1. Ijara muddati: 12 oy, 2026-yil 1-dekabrdan boshlab.',
    '2. Oylik to\'lov: 4 500 000 so\'m, har oyning 5-sanasigacha.',
    '3. Kommunal to\'lovlar ijarachi zimmasida.',
    '4. Shartnoma muddatidan oldin bekor qilinsa, tomonlar',
    '   bir oy oldin yozma ravishda ogohlantiradi.',
    '5. Nizolar muzokara yo\'li bilan, kelishilmasa',
    '   sud tartibida hal qilinadi.',
  ];
  switch (kind) {
    case 0:
      line('IJARA SHARTNOMASI', font: img.arial48, x: w ~/ 2 - 250);
      line('Toshkent shahri                                   24.11.2026', color: grey);
      y += 20;
      for (final s in body) {
        line(s);
      }
    case 1:
      line('Toshkent shahar Yunusobod tuman sudiga', x: w - 640, color: grey);
      line('Karimov Aziz Bahodirovichdan', x: w - 640, color: grey);
      y += 60;
      line('ARIZA', font: img.arial48, x: w ~/ 2 - 90);
      y += 10;
      for (final s in body.take(8)) {
        line(s);
      }
    case 2:
      line('KVITANSIYA No 0458', font: img.arial48, x: 96);
      line('To\'lovchi: Karimov A.B.      Sana: 21.11.2026', color: grey);
      y += 20;
      for (var r = 0; r < 9; r++) {
        img.drawLine(im, x1: 96, y1: y - 8, x2: w - 96, y2: y - 8, color: grey);
        line('${r + 1}.  Xizmat haqi, ${(r + 3) * 25} 000 so\'m', x: 110);
      }
      img.drawLine(im, x1: 96, y1: y - 8, x2: w - 96, y2: y - 8, color: grey, thickness: 2);
      line('Jami: 1 275 000 so\'m', font: img.arial48, x: 96);
    default:
      line('DALOLATNOMA', font: img.arial48, x: w ~/ 2 - 190);
      y += 10;
      for (final s in body.reversed.take(9)) {
        line(s);
      }
  }
  // Imzo va muhr.
  final sy = h - 330;
  for (var i = 0; i < 6; i++) {
    img.drawLine(
      im,
      x1: 170 + i * 40,
      y1: sy + (i.isEven ? 0 : 40),
      x2: 210 + i * 40,
      y2: sy + (i.isEven ? 40 : 0),
      color: img.ColorRgb8(30, 52, 140),
      thickness: 4,
      antialias: true,
    );
  }
  for (final r in [118, 112, 86]) {
    img.drawCircle(im, x: w - 300, y: sy + 20, radius: r, color: blue, antialias: true);
  }
  img.drawString(im, 'TEZKOR', font: img.arial24, x: w - 350, y: sy + 8, color: blue);
  final bytes = im.getBytes(order: img.ChannelOrder.rgb);
  return ScanPixels(w, h, 3, bytes);
}

/// "Telefonda olingan": sarg'ish qog'oz, yorug'lik bir chetdan kamayadi, ixtiyoriy soya, mayda shovqin.
ScanPixels _lit(ScanPixels p, {bool shadow = false, double dim = 0.9}) {
  final out = ScanPixels(p.width, p.height, 3, Uint8List.fromList(p.data));
  final d = out.data;
  final rnd = math.Random(p.width + (shadow ? 7 : 0));
  for (var y = 0; y < p.height; y++) {
    for (var x = 0; x < p.width; x++) {
      final u = x / p.width, v = y / p.height;
      var k = 1.0 - (1 - dim) * (u * 0.4 + v * 0.6) * 2.2;
      if (shadow) {
        // Yumshoq soya (qo'l yoki telefon soyasi) — o'ng past tomonda.
        final dx = u - 0.78, dy = v - 0.72;
        k *= 1 - 0.32 * math.exp(-(dx * dx + dy * dy) / 0.03);
      }
      final n = rnd.nextInt(7) - 3;
      final i = (y * p.width + x) * 3;
      d[i] = (d[i] * k * 0.97 + n).round().clamp(0, 255);
      d[i + 1] = (d[i + 1] * k * 0.93 + n).round().clamp(0, 255);
      d[i + 2] = (d[i + 2] * k * 0.80 + n).round().clamp(0, 255);
    }
  }
  return out;
}

/// Qog'ozni [w]×[h] stol suratiga [corners] (0…1) to'rtburchagida joylaydi.
ScanPixels _onTable(ScanPixels paper, int w, int h, List<double> corners) {
  final out = ScanPixels.blank(w, h);
  final d = out.data;
  final rnd = math.Random(3);
  for (var y = 0; y < h; y++) {
    final grain = (math.sin(y / 9) * 6 + math.sin(y / 31) * 10).round();
    for (var x = 0; x < w; x++) {
      final i = (y * w + x) * 3;
      final n = rnd.nextInt(5) - 2;
      d[i] = (92 + grain + n).clamp(0, 255);
      d[i + 1] = (62 + grain ~/ 2 + n).clamp(0, 255);
      d[i + 2] = (44 + n).clamp(0, 255);
    }
  }
  // Teskari gomografiya: surat pikseli → qog'oz nuqtasi.
  final q = [for (var i = 0; i < 8; i++) corners[i] * (i.isEven ? w : h)];
  final hm = ScanHomography.fromQuad(q);
  final m = [hm.a, hm.b, hm.c, hm.d, hm.e, hm.f, hm.g, hm.h, 1.0];
  final det =
      m[0] * (m[4] * m[8] - m[5] * m[7]) - m[1] * (m[3] * m[8] - m[5] * m[6]) + m[2] * (m[3] * m[7] - m[4] * m[6]);
  final inv = [
    (m[4] * m[8] - m[5] * m[7]) / det,
    (m[2] * m[7] - m[1] * m[8]) / det,
    (m[1] * m[5] - m[2] * m[4]) / det,
    (m[5] * m[6] - m[3] * m[8]) / det,
    (m[0] * m[8] - m[2] * m[6]) / det,
    (m[2] * m[3] - m[0] * m[5]) / det,
    (m[3] * m[7] - m[4] * m[6]) / det,
    (m[1] * m[6] - m[0] * m[7]) / det,
    (m[0] * m[4] - m[1] * m[3]) / det,
  ];
  final pd = paper.data;
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final px = x + 0.5, py = y + 0.5;
      final s = inv[6] * px + inv[7] * py + inv[8];
      final u = (inv[0] * px + inv[1] * py + inv[2]) / s;
      final v = (inv[3] * px + inv[4] * py + inv[5]) / s;
      if (u < 0 || u >= 1 || v < 0 || v >= 1) continue;
      final sx = (u * paper.width).floor(), sy = (v * paper.height).floor();
      final j = (sy * paper.width + sx) * 3;
      final i = (y * w + x) * 3;
      d[i] = pd[j];
      d[i + 1] = pd[j + 1];
      d[i + 2] = pd[j + 2];
    }
  }
  return out;
}
