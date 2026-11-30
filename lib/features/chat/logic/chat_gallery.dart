import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:photo_manager/photo_manager.dart';

import 'picked_chat_file.dart';

/// Galereyaga ruxsat: to'liq, cheklangan (iOS «tanlangan rasmlar»), yo'q yoki bu qurilmada yo'q (Android —
/// ilova `READ_MEDIA_*` so'ramaydi: Play qoidasi; u yerda tizim galereyasi ochiladi).
enum GalleryAccess { full, limited, denied, unsupported }

/// Galereyadagi bitta rasm yoki video.
class GalleryItem {
  const GalleryItem({required this.id, this.video = false, this.duration = Duration.zero});

  final String id;
  final bool video;
  final Duration duration;
}

/// Albom ("So'nggilar", "Selfi", …).
class GalleryAlbum {
  const GalleryAlbum({required this.id, required this.name, required this.count, this.all = false});

  final String id;
  final String name;
  final int count;

  /// Hamma rasmlar (iOS — "Recents").
  final bool all;
}

/// Telefon galereyasi (2026-11-28, egasi: "📎 — Telegram'dagidek, galereya oynaning o'zida"). Testlarda soxtasi.
abstract class ChatGallery {
  /// Galereya oynaning o'zida bo'ladimi (iPhone). Yo'q bo'lsa — Kamera va "Galereyani ochish" (tizim tanlovchisi).
  bool get supported;

  Future<GalleryAccess> request();

  /// Albomlar; birinchisi — hammasi.
  Future<List<GalleryAlbum>> albums();

  /// [album] dagi rasm va videolar, yangisidan eskisiga, [page] — 0 dan.
  Future<List<GalleryItem>> page(String album, {required int page, int size = 60});

  /// Kichik nusxa (kvadrat, ~240 px; null — o'qilmadi).
  Future<Uint8List?> thumbnail(GalleryItem item);

  /// Yuborish uchun fayl (iPhone'da HEIC — JPEG nusxa; video — MP4).
  Future<PickedChatFile?> fileOf(GalleryItem item);

  /// iOS cheklangan ruxsat: "Boshqa rasmlarni tanlash" oynasi.
  Future<void> moreAccess();

  Future<void> openSettings();
}

final chatGalleryProvider = Provider<ChatGallery>((ref) => PhotoManagerChatGallery());

/// `photo_manager` (fluttercandies.com, tasdiqlangan nashriyot) orqali.
class PhotoManagerChatGallery implements ChatGallery {
  final _paths = <String, AssetPathEntity>{};
  final _assets = <String, AssetEntity>{};
  final _thumbs = <String, Uint8List>{};

  /// Kichik nusxalar keshi (xotira ko'p ketmasin).
  static const _thumbCache = 240;

  @override
  bool get supported => Platform.isIOS;

  @override
  Future<GalleryAccess> request() async {
    if (!supported) return GalleryAccess.unsupported;
    final ps = await PhotoManager.requestPermissionExtend();
    if (ps.isAuth) return GalleryAccess.full;
    if (ps.hasAccess) return GalleryAccess.limited;
    return GalleryAccess.denied;
  }

  @override
  Future<List<GalleryAlbum>> albums() async {
    final list = await PhotoManager.getAssetPathList(type: RequestType.common);
    final out = <GalleryAlbum>[];
    for (final p in list) {
      final count = await p.assetCountAsync;
      if (count == 0 && !p.isAll) continue;
      _paths[p.id] = p;
      out.add(GalleryAlbum(id: p.id, name: p.name, count: count, all: p.isAll));
    }
    out.sort((a, b) => a.all == b.all ? 0 : (a.all ? -1 : 1));
    return out;
  }

  @override
  Future<List<GalleryItem>> page(String album, {required int page, int size = 60}) async {
    final path = _paths[album];
    if (path == null) return const [];
    final list = await path.getAssetListPaged(page: page, size: size);
    return [
      for (final a in list)
        if (a.type == AssetType.image || a.type == AssetType.video) _item(a),
    ];
  }

  GalleryItem _item(AssetEntity a) {
    _assets[a.id] = a;
    final video = a.type == AssetType.video;
    return GalleryItem(id: a.id, video: video, duration: video ? a.videoDuration : Duration.zero);
  }

  @override
  Future<Uint8List?> thumbnail(GalleryItem item) async {
    final hit = _thumbs.remove(item.id);
    if (hit != null) return _thumbs[item.id] = hit;
    final a = _assets[item.id];
    if (a == null) return null;
    final bytes = await a.thumbnailDataWithSize(const ThumbnailSize.square(240), quality: 82);
    if (bytes == null) return null;
    _thumbs[item.id] = bytes;
    if (_thumbs.length > _thumbCache) _thumbs.remove(_thumbs.keys.first);
    return bytes;
  }

  @override
  Future<PickedChatFile?> fileOf(GalleryItem item) async {
    final a = _assets[item.id];
    if (a == null) return null;
    final File? f = await a.file;
    if (f == null) return null;
    final ext = f.path.contains('.') ? f.path.split('.').last.toLowerCase() : (item.video ? 'mp4' : 'jpg');
    final base = (a.title ?? '').trim();
    final stem = base.isEmpty ? '${item.video ? 'VID' : 'IMG'}_${a.createDateTime.millisecondsSinceEpoch}' : base;
    final name = stem.contains('.') ? '${stem.substring(0, stem.lastIndexOf('.'))}.$ext' : '$stem.$ext';
    return PickedChatFile(path: f.path, name: name, size: await f.length());
  }

  @override
  Future<void> moreAccess() => PhotoManager.presentLimited();

  @override
  Future<void> openSettings() => PhotoManager.openSetting();
}
