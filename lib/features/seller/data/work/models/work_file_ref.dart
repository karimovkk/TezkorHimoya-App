import 'package:tezkor_himoya_app/core/network/json_read.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/work_json.dart';

/// Fayl havolasi: natija fayli, nazorat ro'yxati dalili yoki chatga
/// yuklangan fayl (`id`, nom, yuklab olish havolasi).
///
/// Web: `normFileRef`, `uploadedRefOf` (`marketRuntime.ts`),
/// `normResultFile` (`marketplace.ts`), `uploadOrderFile` (`order/upload.ts`).
class WorkFileRef {
  const WorkFileRef({required this.id, required this.name, required this.url});

  final String id;
  final String name;

  /// Yuklab olish yo'li (Bearer bilan, faqat backenddan).
  final String url;

  bool get isEmpty => id.isEmpty && url.isEmpty && name.isEmpty;

  /// Matn (faqat id) yoki obyekt.
  factory WorkFileRef.fromJson(Object? v) {
    if (v is String) return WorkFileRef(id: v.trim(), name: '', url: '');
    final d = dict(v);
    return WorkFileRef(
      id: trimmed(d['id'] ?? d['file_id']),
      name: trimmed(d['name'] ?? d['file_name'] ?? d['filename']),
      url: trimmed(d['download_url'] ?? d['url']),
    );
  }

  /// Buyurtma natijasi fayli (`file_id` avval).
  factory WorkFileRef.result(Map<String, dynamic> d) => WorkFileRef(
        id: str(d['file_id'] ?? d['id']),
        name: str(d['file_name'] ?? d['name']),
        url: str(d['download_url'] ?? d['url']),
      );

  /// Yuklash javobi: fayl obyekti, `meta` yoki xabar ichida bo'lishi mumkin.
  factory WorkFileRef.uploaded(Map<String, dynamic> d, String fallbackName) {
    final inner = dict(d['file'] ?? d['upload'] ?? d['attachment'] ?? d['data']);
    final meta = dict(d['meta']);
    final msg = dict(d['message']);
    final msgFile = dict(msg['file']);
    final msgMeta = dict(msg['meta']);
    final name = firstText([
      d['name'],
      d['file_name'],
      d['filename'],
      d['original_name'],
      inner['name'],
      inner['file_name'],
      inner['filename'],
      meta['file_name'],
      msgFile['file_name'],
      msgMeta['file_name'],
    ]);
    return WorkFileRef(
      id: firstText([d['file_id'], inner['id'], inner['file_id'], d['id'], msg['id']]),
      name: name.isNotEmpty ? name : fallbackName,
      url: firstText([
        d['download_url'],
        d['url'],
        d['file_url'],
        inner['download_url'],
        inner['url'],
        meta['download_url'],
        msgFile['download_url'],
        msgMeta['download_url'],
      ]),
    );
  }

  /// Xavfsiz chat xabari (`POST /secure-chats/{room}/messages/upload`):
  /// id — xabar id, fayl `meta` da; havola bo'lmasa xabar fayli yo'li.
  factory WorkFileRef.secureMessage(Map<String, dynamic> d, {required String roomId, required String fallbackName}) {
    final meta = dict(d['meta']);
    final id = str(d['id']);
    final name = str(meta['file_name']);
    final url = str(meta['download_url']);
    return WorkFileRef(
      id: id,
      name: name.isNotEmpty ? name : fallbackName,
      url: url.isNotEmpty
          ? url
          : '/secure-chats/${Uri.encodeComponent(roomId)}/messages/${Uri.encodeComponent(id)}/file',
    );
  }
}
