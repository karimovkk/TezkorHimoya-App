import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// "Mijozdan hujjat so'rash" bildirishnomasi va socket hodisasini taniydi.
///
/// Backend hodisa nomini hali aytmagan (web kodida yo'q — `docs/OCHIQ_SAVOLLAR`):
/// tanish qoidalari keng, lekin hujjat shablonlari oqimini (`document_request.*`,
/// `document_request_created`, `document_request_file_ready`) HECH QACHON ushlamaydi.
abstract final class DocRequestEvents {
  /// Backend aniq nomni aytgach shu yerga yoziladi.
  static const known = <String>{};

  static const _sources = {'workspace', 'workspace_document_request', 'workspace_document_requests'};

  /// Hodisa shu imkoniyatnikimi.
  static bool isWorkspaceEvent(String event, Map<String, dynamic> data) {
    final e = event.trim().toLowerCase();
    if (known.contains(e)) return true;
    if (e.startsWith('workspace') && e.contains('document')) return true;
    if (e.endsWith('document_requested')) return true;
    for (final key in const ['source', 'scope', 'kind']) {
      if (_sources.contains(str(data[key]).trim().toLowerCase())) return true;
    }
    return str(data['workspace_document_request_id']).trim().isNotEmpty;
  }

  /// Socket kadri (`{event, data|payload, …}`) ro'yxatni yangilash belgisimi:
  /// to'g'ridan-to'g'ri hodisa yoki shu turdagi bildirishnoma.
  static bool isSignal(Map<String, dynamic> frame) {
    final event = str(frame['event']);
    final payload = dict(frame['data']).isNotEmpty ? dict(frame['data']) : dict(frame['payload']);
    if (isWorkspaceEvent(event, payload)) return true;
    // `notification.created` ichida: {notification: {event|type, data}}.
    final n = dict(payload['notification']).isNotEmpty ? dict(payload['notification']) : payload;
    final inner = str(n['event']).isNotEmpty ? str(n['event']) : str(n['type']);
    return inner.isNotEmpty && isWorkspaceEvent(inner, dict(n['data']));
  }

  /// Kadr ro'yxatni qayta o'qitishga arziydimi: [isSignal] yoki hujjat/fayl
  /// turidagi `notification.created` (hodisa, tur, bo'lim yoki manba nomida
  /// `document` / `workspace` / `file`). Chat va buyurtma
  /// bildirishnomalari `GET /workspace/document-requests` yubormaydi. Aniq
  /// nom backenddan kelgach [known] ga yoziladi.
  static bool mayConcern(Map<String, dynamic> frame) {
    if (isSignal(frame)) return true;
    if (str(frame['event']) != 'notification.created') return false;
    final payload = dict(frame['data']).isNotEmpty ? dict(frame['data']) : dict(frame['payload']);
    var n = dict(frame['notification']);
    if (n.isEmpty) n = dict(payload['notification']);
    if (n.isEmpty) n = payload.isNotEmpty ? payload : frame;
    final data = {...dict(n['meta']), ...dict(n['metadata']), ...dict(n['data'])};
    final words = [
      n['event'],
      n['event_type'],
      n['type'],
      n['kind'],
      n['category'],
      n['source'],
      data['event'],
      data['category'],
      data['source'],
      data['scope'],
      data['kind'],
    ].map((v) => str(v).toLowerCase()).join(' ');
    if (_docWords.hasMatch(words)) return true;
    return requestIdOf(data).isNotEmpty;
  }

  static final _docWords = RegExp(r'document|workspace|file');

  /// So'rov id si: `workspace_document_request_id` | `request_id` |
  /// `document_request_id` | `request.id` ('' — yo'q).
  static String requestIdOf(Map<String, dynamic> data) {
    for (final v in [
      data['workspace_document_request_id'],
      data['request_id'],
      data['document_request_id'],
      dict(data['request'])['id'],
    ]) {
      final id = str(v).trim();
      if (id.isNotEmpty) return id;
    }
    return '';
  }
}
