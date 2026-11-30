import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/doc_requests/doc_picker.dart' show SystemDocPicker;
import 'package:tezkor_himoya_app/core/security/app_lock_trip.dart';
import 'package:tezkor_himoya_app/features/scanner/data/scan_pdf_options.dart';
import 'package:tezkor_himoya_app/features/scanner/data/scan_pdf_writer.dart';
import 'package:tezkor_himoya_app/features/scanner/data/scan_renderer.dart';
import 'package:tezkor_himoya_app/features/scanner/data/scan_text_reader.dart';

/// PDF yig'uvchi ([ScanPdfWriter], fon isolate'da) — testlarda soxtasi.
class ScanPdfBuilder {
  const ScanPdfBuilder();

  /// [outPath] ga yozadi; natija — hajm (bayt). Xato — [ScanPdfException].
  Future<int> build({
    required List<ScanPdfPage> pages,
    required String outPath,
    required String title,
    ScanPdfOptions options = const ScanPdfOptions(),
  }) => ScanPdfWriter.writeInBackground(pages: pages, outPath: outPath, title: title, options: options);
}

final scanPdfBuilderProvider = Provider<ScanPdfBuilder>((ref) => const ScanPdfBuilder());

/// Sahifa tahririni (kesish, filtr) to'liq o'lchamdagi JPEG qiluvchi — testlarda soxtasi.
final scanRendererProvider = Provider<ScanRenderer>((ref) => ScanRenderer());

/// Sahifa matnini o'qish (iPhone, Apple Vision) — testlarda soxtasi.
final scanTextReaderProvider = Provider<ScanTextReader>((ref) => ScanTextReader());

/// "Skanerlarim" eskizi: birinchi sahifa A4 varaq ko'rinishida (PDF'dagidek —
/// oq varaq, rasm nisbati saqlanib o'rtada, burilishi bilan), PNG.
class ScanThumbnailer {
  const ScanThumbnailer();

  /// Eskiz eni (piksel): ro'yxatdagi 56 pt eskizga 3× ekranda ham yetadi.
  static const width = 240;

  /// O'qib bo'lmasa — null (skan eskizsiz saqlanadi).
  Future<Uint8List?> render(ScanPdfPage page) async {
    try {
      final bytes = await File(page.path).readAsBytes();
      final turns = page.turns % 4;
      final sideways = turns.isOdd;
      final codec = await ui.instantiateImageCodec(
        bytes,
        targetWidth: sideways ? null : width,
        targetHeight: sideways ? width : null,
      );
      final ui.Image image;
      try {
        image = (await codec.getNextFrame()).image;
      } finally {
        codec.dispose();
      }
      try {
        final dw = (sideways ? image.height : image.width).toDouble();
        final dh = (sideways ? image.width : image.height).toDouble();
        final landscape = dw > dh;
        final pw = width.toDouble();
        final ph = landscape
            ? pw * ScanPdfWriter.a4Short / ScanPdfWriter.a4Long
            : pw * ScanPdfWriter.a4Long / ScanPdfWriter.a4Short;
        final s = math.min(pw / dw, ph / dh);
        final recorder = ui.PictureRecorder();
        final canvas = ui.Canvas(recorder)
          ..drawRect(ui.Rect.fromLTWH(0, 0, pw, ph), ui.Paint()..color = const ui.Color(0xFFFFFFFF))
          ..translate(pw / 2, ph / 2)
          ..rotate(turns * math.pi / 2);
        final w = image.width * s;
        final h = image.height * s;
        canvas.drawImageRect(
          image,
          ui.Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
          ui.Rect.fromLTWH(-w / 2, -h / 2, w, h),
          ui.Paint()..filterQuality = ui.FilterQuality.medium,
        );
        final picture = recorder.endRecording();
        final out = await picture.toImage(pw.round(), ph.round());
        picture.dispose();
        try {
          final data = await out.toByteData(format: ui.ImageByteFormat.png);
          return data?.buffer.asUint8List();
        } finally {
          out.dispose();
        }
      } finally {
        image.dispose();
      }
    } catch (_) {
      return null;
    }
  }
}

final scanThumbnailerProvider = Provider<ScanThumbnailer>((ref) => const ScanThumbnailer());

/// Galereyadan suratlar (iPhone; Android'da ML Kit skanerining o'zida
/// galereya bor): tanlangan tartibda, asl ko'rinishida (HEIC ham — native qism
/// o'zi o'qiydi). Ilova qulfi turganda ochilmaydi; ochilishidan oldin "safar".
class ScanGallery {
  const ScanGallery();

  Future<List<String>> pick() async {
    if (AppLockTrip.blocking) return const [];
    AppLockTrip.expectReturn();
    final files = await FilePicker.pickFiles(
      type: FileType.image,
      darwinOptions: const DarwinOptions(assetRepresentationMode: DarwinAssetRepresentationMode.current),
    );
    return [
      for (final f in files)
        if (f.path case final String p when p.isNotEmpty) p,
    ];
  }

  /// Tanlagich nusxalari (vaqtinchalik papkada) — varaq bo'lgach o'chiriladi.
  Future<void> discard(List<String> paths) async {
    for (final p in paths) {
      await SystemDocPicker.discardTemp(p);
    }
  }
}

final scanGalleryProvider = Provider<ScanGallery>((ref) => const ScanGallery());
