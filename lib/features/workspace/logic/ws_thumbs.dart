import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import 'package:tezkor_himoya_app/core/doc_requests/doc_request_paths.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/files/pdf_page_images.dart';

import 'package:tezkor_himoya_app/features/workspace/data/models/workspace_file.dart';
import 'package:tezkor_himoya_app/features/workspace/data/workspace_repository.dart';

/// Fayllarim to'ridagi kichik nusxalar (2026-11-26, egasi: iPhone "Fayllar"idek — "fayl ustida
/// mazmuni ko'rinsin", "tez ishlamay qolmasin"):
/// - faqat rasm (≤ [maxImageBytes]) va PDF (≤ [maxPdfBytes], 1-varaq);
/// - bir vaqtda ko'pi bilan [parallel] ta yuklanadi (qolgani navbatda);
/// - natija ~[side] px PNG bo'lib telefonning vaqtinchalik papkasida saqlanadi (`ws_thumbs/`) —
///   keyingi ochilishda tarmoq yo'q; xotirada ham turadi (sessiya davomida);
/// - xato yoki katta fayl — null (o'rnida tur belgisi chiziladi).
///
/// Kalit — [WsThumbKey] (yozuv: qiymat bo'yicha teng — har chizishda qayta yuklanmaydi).
final wsThumbProvider = FutureProvider.family<Uint8List?, WsThumbKey>((ref, k) async {
  final f = k.file;
  if (!WsThumbs.eligible(f)) return null;
  final repo = ref.read(workspaceRepositoryProvider);
  // Server tayyorlagan kichik nusxa bo'lsa — faqat u yuklanadi (butun fayl emas).
  final thumb = docRequestFilePath(f.thumbnailUrl);
  if (thumb != null) {
    return WsThumbs.load(f, () async => (await repo.download(thumb)).bytes, ready: true);
  }
  return WsThumbs.load(f, () => WsThumbs.fetch(repo, f));
});

typedef WsThumbKey = ({
  String id,
  String name,
  int size,
  String mime,
  int stamp,
  String download,
  String url,
  String thumb,
});

extension WsThumbKeyFile on WsThumbKey {
  WorkspaceFile get file => WorkspaceFile(
    id: id,
    fileName: name,
    size: size,
    mimeType: mime,
    extension: WorkspaceFile.extensionOf(name),
    downloadUrl: download,
    fileUrl: url,
    thumbnailUrl: thumb,
    createdAt: stamp == 0 ? null : DateTime.fromMillisecondsSinceEpoch(stamp),
  );
}

abstract final class WsThumbs {
  static WsThumbKey keyOf(WorkspaceFile f) => (
    id: f.id,
    name: f.fileName,
    size: f.size,
    mime: f.mimeType,
    stamp: f.createdAt?.millisecondsSinceEpoch ?? 0,
    download: f.downloadUrl,
    url: f.fileUrl,
    thumb: f.thumbnailUrl,
  );

  /// Fayl baytlari: imzolangan havola, bo'lmasa `download_url` / `file_url` (faqat o'z backendimiz, Bearer).
  static Future<List<int>> fetch(WorkspaceRepository repo, WorkspaceFile f) async {
    final signed = await repo.downloadSigned(f.id);
    if (signed != null) return signed.bytes;
    for (final url in {f.downloadUrl, f.fileUrl}) {
      final path = docRequestFilePath(url);
      if (path != null) return (await repo.download(path)).bytes;
    }
    throw StateError('no file url');
  }

  static const side = 240;
  static const parallel = 2;
  static const maxImageBytes = 8 * 1024 * 1024;
  static const maxPdfBytes = 12 * 1024 * 1024;

  static int _running = 0;
  static final _queue = <Completer<void>>[];

  static bool eligible(WorkspaceFile f) =>
      f.thumbnailUrl.isNotEmpty ||
      switch (f.kind) {
        WorkspaceFileKind.image => f.size <= 0 || f.size <= maxImageBytes,
        WorkspaceFileKind.pdf => f.size <= 0 || f.size <= maxPdfBytes,
        _ => false,
      };

  static Future<Directory> _dir() async {
    final dir = Directory('${(await getTemporaryDirectory()).path}${Platform.pathSeparator}ws_thumbs');
    await dir.create(recursive: true);
    return dir;
  }

  static String _cacheName(WorkspaceFile f) =>
      '${f.id.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_')}-${f.size}-${f.createdAt?.millisecondsSinceEpoch ?? 0}.png';

  /// [ready] — server bergan kichik nusxa (rasm; PDF bo'lsa ham u allaqachon rasm).
  static Future<Uint8List?> load(WorkspaceFile f, Future<List<int>> Function() fetch, {bool ready = false}) async {
    try {
      final cached = File('${(await _dir()).path}${Platform.pathSeparator}${_cacheName(f)}');
      if (cached.existsSync()) return await cached.readAsBytes();
      await _acquire();
      try {
        final bytes = await fetch();
        final png = !ready && f.kind == WorkspaceFileKind.pdf ? await _pdf(bytes) : await _image(bytes);
        if (png != null) await cached.writeAsBytes(png, flush: true);
        return png;
      } finally {
        _release();
      }
    } catch (_) {
      return null;
    }
  }

  static Future<void> _acquire() async {
    if (_running < parallel) {
      _running++;
      return;
    }
    final c = Completer<void>();
    _queue.add(c);
    await c.future;
  }

  static void _release() {
    if (_queue.isNotEmpty) {
      _queue.removeAt(0).complete();
    } else {
      _running--;
    }
  }

  static Future<Uint8List?> _image(List<int> bytes) async {
    final buffer = await ui.ImmutableBuffer.fromUint8List(Uint8List.fromList(bytes));
    final descriptor = await ui.ImageDescriptor.encoded(buffer);
    final long = descriptor.width > descriptor.height ? descriptor.width : descriptor.height;
    final k = long > side ? side / long : 1.0;
    final codec = await descriptor.instantiateCodec(
      targetWidth: (descriptor.width * k).round().clamp(1, side),
      targetHeight: (descriptor.height * k).round().clamp(1, side),
    );
    final frame = await codec.getNextFrame();
    codec.dispose();
    descriptor.dispose();
    buffer.dispose();
    return _png(frame.image);
  }

  static Future<Uint8List?> _pdf(List<int> bytes) async {
    final pdf = await PdfPageImages.open(bytes);
    try {
      if (pdf.pageCount == 0) return null;
      return await _png(await pdf.render(0, side.toDouble()));
    } finally {
      pdf.dispose();
    }
  }

  static Future<Uint8List?> _png(ui.Image image) async {
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      return data?.buffer.asUint8List();
    } finally {
      image.dispose();
    }
  }
}
