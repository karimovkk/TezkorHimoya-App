import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// `/ws/users/me` dagi hujjat so'rovi hodisasi (to'g'ridan-to'g'ri yoki
/// `notification.created` ichida keladi). Ilova uni faqat "qayta o'qi"
/// signali sifatida ishlatadi.
///
/// Web: `docRealtimeOf` (`law/lib/services/backend.ts`).
class DocRealtimeEvent {
  const DocRealtimeEvent({required this.name, required this.ids});

  /// Hodisa nomi (`document_request.claimed`, ...).
  final String name;

  /// Tegishli hujjat so'rovi identifikatorlari (bo'sh bo'lishi mumkin).
  final List<String> ids;

  /// Operator mijoz uchun yangi so'rov yaratdi.
  bool get created => name == 'support.assist_document_request_created';

  /// Hujjatga oid hodisa bo'lmasa — null.
  static DocRealtimeEvent? tryParse(Map<String, dynamic> ev) {
    var name = str(ev['event']);
    var src = ev;
    if (name == 'notification.created') {
      final n = dict(ev['notification']);
      src = dict(n['data'] ?? n['meta']);
      name = str(src['event']);
    }
    final ours =
        name.startsWith('document_request.') ||
        name.startsWith('document_review_') ||
        name == 'support.assist_document_request_created';
    if (!ours) return null;
    final action = dict(src['action'] ?? dict(src['message'])['action']);
    final ids = <String>{};
    void add(Object? v) {
      final s = v is String || v is num ? '$v'.trim() : '';
      if (s.isNotEmpty) ids.add(s);
    }

    for (final x in [src, action, dict(src['lawyer_request']), dict(action['lawyer_request'])]) {
      add(x['document_request_id']);
      add(x['request_id']);
    }
    for (final x in [dict(src['document_request']), dict(action['document_request'])]) {
      add(x['document_request_id']);
      if (strOrNull(x['document_request_id']) == null) add(x['id']);
    }
    add(dict(src['request'])['id']);
    add(dict(action['request'])['id']);
    return DocRealtimeEvent(name: name, ids: ids.toList());
  }
}
