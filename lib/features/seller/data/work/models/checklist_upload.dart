import 'package:tezkor_himoya_app/core/network/json_read.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/work_json.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/work_paths.dart';

/// Nazorat ro'yxati dalil fayllarini yuklash sozlamasi (`file_upload`).
///
/// Web: `normFileUpload` (`marketRuntime.ts`).
class ChecklistUpload {
  const ChecklistUpload({
    required this.url,
    required this.method,
    required this.field,
    required this.fields,
    required this.maxBytes,
    required this.accept,
  });

  /// Backend yo'li (tekshirilgan).
  final String url;

  /// `POST` yoki `PUT`.
  final String method;

  /// Fayl maydoni nomi (standart `file`).
  final String field;

  /// Qo'shimcha forma maydonlari.
  final Map<String, String> fields;

  /// 0 — cheklov aytilmagan.
  final int maxBytes;
  final List<String> accept;

  /// Yo'l xavfsiz bo'lmasa null.
  static ChecklistUpload? tryParse(Object? v) {
    if (v is String) {
      final url = workUploadPath(v);
      return url.isEmpty
          ? null
          : ChecklistUpload(url: url, method: 'POST', field: 'file', fields: const {}, maxBytes: 0, accept: const []);
    }
    final d = dict(v);
    final url = workUploadPath(d['url'] ?? d['upload_url'] ?? d['endpoint'] ?? d['href']);
    if (url.isEmpty) return null;
    final mb = numOrNull(d['max_size_mb'] ?? d['max_file_size_mb'] ?? d['max_mb']);
    final bytes = numOrNull(d['max_size_bytes'] ?? d['max_file_size_bytes'] ?? d['max_bytes'] ?? d['max_size']);
    final acceptRaw = [
      d['accept'],
      d['allowed_mime_types'],
      d['mime_types'],
      d['allowed_extensions'],
      d['allowed_types'],
    ].firstWhere((x) => x is List, orElse: () => const []);
    final extra = <String, String>{};
    dict(d['fields'] ?? d['form_fields'] ?? d['extra_fields']).forEach((k, x) {
      if (x is String || x is num || x is bool) extra[k] = '$x';
    });
    final field = trimmed(d['field'] ?? d['field_name'] ?? d['form_field'] ?? d['file_field']);
    return ChecklistUpload(
      url: url,
      method: trimmed(d['method']).toUpperCase() == 'PUT' ? 'PUT' : 'POST',
      field: field.isNotEmpty ? field : 'file',
      fields: extra,
      maxBytes: bytes != null && bytes > 0 ? bytes.round() : (mb != null && mb > 0 ? (mb * 1024 * 1024).round() : 0),
      accept: strList(acceptRaw),
    );
  }

  /// Xavfsiz chat xabariga yuklanadimi (`message_type`, `content` qo'shiladi).
  bool get isSecureChatUpload => RegExp(r'^/secure-chats/[^/]+/messages/upload$').hasMatch(url);
}
