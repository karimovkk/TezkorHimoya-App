import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_source.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/files/doc_file_error.dart';

/// PDF varaqlari — asl ko'rinishda, tizimning o'zi chizadi (kanal
/// `tezkor/pdf_pages`: iOS — PDFKit/CoreGraphics, `ios/Runner/PdfPagesBridge.swift`;
/// Android — `PdfRenderer`, `PdfPagesPlugin.kt`). Varaq oq fonda PNG bo'lib keladi.
///
/// - [open]: baytlar ilovaning vaqtinchalik papkasidagi alohida faylga yoziladi
///   (tizim o'quvchilari fayl yo'lini talab qiladi) va [dispose] da o'chiriladi.
///   Parol bilan himoyalangan yoki buzilgan fayl — [DocFileException].
/// - Oxirgi chizilgan bir nechta varaq xotirada turadi ([cacheLimit]); ko'ruvchi
///   oladigan rasm — nusxa (`ui.Image.clone`): u bo'shatsa ham kesh buzilmaydi.
/// - Bir varaq bir vaqtda bir marta chiziladi — takror so'rov o'shani kutadi.
/// - Rasm o'lchami cheklangan ([maxWidthPx], [pixelLimit]): juda katta
///   kattalashtirishda xotira to'lib qolmasin.
/// - Xotirasi kam telefonda (≤ 4 GB — tizim `open` javobida `memory` ni
///   beradi) kesh 2 varaq va varaq rasmi ≤ 4 MP (2026-11-21, issiqlik
///   tekshiruvi: 3 × 8 MP ≈ 96 MB eski telefonda og'ir edi).
///
/// Egasi — ko'ruvchi: u yopilganda [dispose] ni o'zi chaqiradi. Har ochishga
/// yangi nusxa kerak — `DocSource.load(() async => DocSource.pages(await PdfPageImages.open(bytes)))`.
class PdfPageImages implements DocPageImages {
  PdfPageImages._(this._handle, this._sizes, this._file, {int? memoryBytes})
    : cacheLimit = lowMemory(memoryBytes) ? lowMemoryCacheSize : cacheSize,
      pixelLimit = lowMemory(memoryBytes) ? lowMemoryMaxPixels : maxPixels;

  static const channelName = 'tezkor/pdf_pages';
  static const _channel = MethodChannel(channelName);

  /// Xotirada saqlanadigan chizilgan varaqlar soni (har biri ≤ 32 MB):
  /// ekrandagi va yonidagi varaqlarga yetadi.
  static const cacheSize = 3;

  /// Rasm eni chegarasi (piksel).
  static const maxWidthPx = 4096.0;

  /// Bitta varaq rasmining eng ko'p piksellari (≈ 32 MB, ARGB): A4 — ≈ 2380 px
  /// enida (393 pt ekranda ≈ 2,2× aniqlik); undan kattasi telefon xotirasiga og'ir.
  static const maxPixels = 8000000;

  /// Xotirasi kam telefon: tizim ko'rsatgan umumiy xotira shundan oshmaydi.
  /// "4 GB" telefonlar 3,6–4,0 GiB ko'rsatadi, "6 GB" lilar — 5,5 GiB dan ko'p.
  static const lowMemoryBytes = 4608 * 1024 * 1024;

  /// Xotirasi kam telefonda: keshdagi varaqlar soni…
  static const lowMemoryCacheSize = 2;

  /// …va bitta varaq rasmi (≈ 16 MB; A4 — ≈ 1680 px enida, 375 pt ekranda ≈ 1,5×).
  static const lowMemoryMaxPixels = 4000000;

  /// [memoryBytes] (tizimdan; noma'lum — null) xotirasi kam telefonnikimi.
  static bool lowMemory(int? memoryBytes) => memoryBytes != null && memoryBytes > 0 && memoryBytes <= lowMemoryBytes;

  /// Shu hujjat uchun: keshdagi varaqlar soni ([cacheSize] yoki [lowMemoryCacheSize]).
  final int cacheLimit;

  /// Shu hujjat uchun: bitta varaq rasmining eng ko'p piksellari.
  final int pixelLimit;

  /// Vaqtinchalik papka (testlarda almashtiriladi).
  @visibleForTesting
  static Future<Directory> Function() tempDirectory = getTemporaryDirectory;

  /// Shu papkadagi eski fayllar (ilova kutilmaganda yopilgan bo'lsa) bir marta tozalanadi.
  static bool _swept = false;

  final int _handle;
  final List<ui.Size> _sizes;
  final File _file;

  /// Chizilgan varaqlar: eng yangisi — oxirida.
  final _cache = <int, ui.Image>{};
  final _pending = <int, ({int width, Future<ui.Image> image})>{};
  bool _disposed = false;

  /// [bytes] — PDF fayli. Tizimning o'zi ochadi; ochib bo'lmasa — [DocFileException].
  static Future<PdfPageImages> open(List<int> bytes) async {
    final File file;
    try {
      final dir = Directory('${(await tempDirectory()).path}/doc_viewer');
      await dir.create(recursive: true);
      await _sweep(dir);
      file = File('${dir.path}/${_randomName()}.pdf');
      await file.writeAsBytes(bytes, flush: true);
    } catch (_) {
      // Vaqtinchalik papka yo'q yoki yozib bo'lmadi (testda — plagin yo'q).
      throw DocFileException(DocFileProblem.unsupported);
    }
    Map<String, Object?>? reply;
    try {
      reply = await _channel.invokeMapMethod<String, Object?>('open', {'path': file.path});
    } on PlatformException catch (e) {
      await _delete(file);
      throw DocFileException(e.code == 'encrypted' ? DocFileProblem.encrypted : DocFileProblem.damaged);
    } on MissingPluginException {
      await _delete(file);
      throw DocFileException(DocFileProblem.unsupported);
    }
    final handle = (reply?['handle'] as num?)?.toInt();
    final count = (reply?['pageCount'] as num?)?.toInt() ?? 0;
    if (handle == null || count <= 0) {
      if (handle != null) unawaited(_closeHandle(handle));
      await _delete(file);
      throw DocFileException(DocFileProblem.damaged);
    }
    final memory = (reply?['memory'] as num?)?.toInt();
    return PdfPageImages._(handle, _sizesOf(reply?['sizes'], count), file, memoryBytes: memory);
  }

  /// `[w0, h0, w1, h1, …]` (pt). Yetmagan yoki noto'g'ri qiymat — oldingi varaqniki (A4).
  static List<ui.Size> _sizesOf(Object? raw, int count) {
    final values = raw is List ? raw : const [];
    final out = <ui.Size>[];
    var last = const ui.Size(595.28, 841.89);
    for (var i = 0; i < count; i++) {
      final w = 2 * i + 1 < values.length ? values[2 * i] : null;
      final h = 2 * i + 1 < values.length ? values[2 * i + 1] : null;
      if (w is num && h is num && w > 0 && h > 0 && w.isFinite && h.isFinite) {
        last = ui.Size(w.toDouble(), h.toDouble());
      }
      out.add(last);
    }
    return out;
  }

  @override
  int get pageCount => _sizes.length;

  @override
  ui.Size pageSizePt(int index) => _sizes[index.clamp(0, _sizes.length - 1)];

  @override
  Future<ui.Image> render(int index, double widthPx) async {
    if (_disposed) throw StateError('PdfPageImages: disposed');
    if (index < 0 || index >= pageCount) throw RangeError.index(index, _sizes, 'index');
    final width = widthFor(index, widthPx);
    final cached = _cache.remove(index);
    if (cached != null) {
      _cache[index] = cached;
      if (cached.width >= width * 0.9) return cached.clone();
    }
    var job = _pending[index];
    if (job == null || job.width < width * 0.9) {
      job = (width: width, image: _drawToCache(index, width));
      _pending[index] = job;
    }
    final ui.Image image;
    try {
      image = await job.image;
    } finally {
      if (identical(_pending[index], job)) _pending.remove(index);
    }
    // Rasm keshniki (dispose uni bo'shatgan bo'lishi mumkin) — chaqiruvchiga nusxa.
    if (_disposed) throw StateError('PdfPageImages: disposed');
    return image.clone();
  }

  /// Chizadi va keshga qo'yadi; keshdagi rasmni qaytaradi (egasi — kesh).
  Future<ui.Image> _drawToCache(int index, int width) async {
    final image = await _draw(index, width);
    if (_disposed) {
      image.dispose();
      throw StateError('PdfPageImages: disposed');
    }
    final old = _cache.remove(index);
    if (old != null && old.width > image.width) {
      // Kattaroq rasm allaqachon bor (boshqa so'rov oldinroq tugagan) — o'sha qoladi.
      _cache[index] = old;
      image.dispose();
      return old;
    }
    old?.dispose();
    _cache[index] = image;
    while (_cache.length > cacheLimit) {
      _cache.remove(_cache.keys.first)?.dispose();
    }
    return image;
  }

  /// Chiziladigan en (piksel): [maxWidthPx] va [pixelLimit] dan oshmaydi.
  @visibleForTesting
  int widthFor(int index, double widthPx) {
    final s = pageSizePt(index);
    final aspect = s.width <= 0 ? math.sqrt2 : s.height / s.width;
    var w = widthPx.isFinite ? widthPx : 1000.0;
    w = w.clamp(64.0, maxWidthPx);
    final byPixels = math.sqrt(pixelLimit / math.max(0.05, aspect));
    return math.min(w, byPixels).round();
  }

  Future<ui.Image> _draw(int index, int width) async {
    final png = await _channel.invokeMethod<Uint8List>('render', {'handle': _handle, 'page': index, 'width': width});
    if (png == null || png.isEmpty) throw DocFileException(DocFileProblem.damaged);
    final codec = await ui.instantiateImageCodec(png);
    try {
      return (await codec.getNextFrame()).image;
    } finally {
      codec.dispose();
    }
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    for (final image in _cache.values) {
      image.dispose();
    }
    _cache.clear();
    // Tizimdagi hujjat yopiladi (navbatdagi chizishlardan keyin), so'ng fayl o'chiriladi.
    unawaited(_closeHandle(_handle).whenComplete(() => _delete(_file)));
  }

  static Future<void> _closeHandle(int handle) async {
    try {
      await _channel.invokeMethod<void>('close', {'handle': handle});
    } catch (_) {
      // Yopilgan yoki kanal yo'q — muhim emas.
    }
  }

  static Future<void> _delete(File file) async {
    try {
      if (file.existsSync()) await file.delete();
    } catch (_) {}
  }

  /// Bir kundan eski fayllar (ilova kutilmaganda yopilgan bo'lsa qolganlari).
  static Future<void> _sweep(Directory dir) async {
    if (_swept) return;
    _swept = true;
    final limit = DateTime.now().subtract(const Duration(days: 1));
    try {
      await for (final e in dir.list()) {
        if (e is File && e.statSync().modified.isBefore(limit)) await _delete(e);
      }
    } catch (_) {}
  }

  static final _random = math.Random.secure();

  static String _randomName() =>
      List.generate(12, (_) => _random.nextInt(256).toRadixString(16).padLeft(2, '0')).join();
}
