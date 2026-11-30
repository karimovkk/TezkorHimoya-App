import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Muharrir sessiyasi (`GET /lawyers/me/document-requests/{id}/editor`).
///
/// Yo'llar javobda bo'lmasa yozuv id dan yasaladi (`…/editor/file`,
/// `…/editor/draft`, `…/editor/finalize`).
///
/// Web: `normEditorSession` (`law/lib/services/backend.ts`).
class DocEditorSession {
  const DocEditorSession({
    required this.recordId,
    required this.sessionId,
    required this.provider,
    required this.configured,
    required this.fileUrl,
    required this.draftUrl,
    required this.finalizeUrl,
    this.draftText = '',
    this.draftSavedAt,
  });

  final String recordId;
  final String sessionId;
  final String provider;

  /// OnlyOffice ulanganmi. Ulangan bo'lsa hujjat veb-saytdagi muharrirda
  /// tahrirlanadi va server matnli qoralamani e'tiborsiz qoldiradi (ilovada
  /// qoralama maydoni ko'rsatilmaydi).
  final bool configured;

  /// Muharrirdagi DOCX (yuklab olish).
  final String fileUrl;
  final String draftUrl;
  final String finalizeUrl;

  /// Saqlangan matnli qoralama (2026-11-23: `draft {content_html,
  /// content_text, document_json, saved_at}`): `content_text`, u bo'sh bo'lsa
  /// `content_html` dan oddiy matn. '' — qoralama yo'q.
  final String draftText;

  /// Qoralama saqlangan vaqt (`draft.saved_at`, bo'lmasa `last_saved_at`).
  final DateTime? draftSavedAt;

  factory DocEditorSession.fromJson(Map<String, dynamic> d, {String fallbackRecordId = ''}) {
    final oo = d['onlyoffice'] is Map ? dict(d['onlyoffice']) : null;
    final file = dict(d['file']);
    final own = str(d['record_id']);
    final rid = own.isNotEmpty ? own : fallbackRecordId;
    final base = rid.isNotEmpty ? '/lawyers/me/document-requests/${Uri.encodeComponent(rid)}/editor' : '';
    String orBase(Object? v, String tail) {
      final s = str(v);
      return s.isNotEmpty ? s : (base.isNotEmpty ? '$base$tail' : '');
    }

    final draft = dict(d['draft']);
    final text = str(draft['content_text']);
    return DocEditorSession(
      draftText: text.trim().isNotEmpty ? text : plainTextOfHtml(str(draft['content_html'])),
      draftSavedAt: dateOf(draft['saved_at']) ?? dateOf(d['last_saved_at']),
      recordId: rid,
      sessionId: str(d['session_id']),
      provider: str(d['provider']),
      configured: oo == null
          ? false
          : (oo['configured'] is bool ? oo['configured'] as bool : strOrNull(oo['document_server_url']) != null),
      fileUrl: orBase(file['download_url'], '/file'),
      draftUrl: orBase(d['draft_url'], '/draft'),
      finalizeUrl: orBase(d['finalize_url'], '/finalize'),
    );
  }
}

/// HTML qoralamadan oddiy matn: bloklar (`<p>`, `<div>`, `<li>`, `<h1-6>`) va
/// `<br>` — yangi qator, qolgan teglar olib tashlanadi, asosiy belgilar
/// (`&amp;` va h.k.) ochiladi. Faqat matnli maydonda ko'rsatish uchun.
String plainTextOfHtml(String html) {
  if (html.trim().isEmpty) return '';
  var t = html.replaceAll(RegExp(r'<\s*br\s*/?>', caseSensitive: false), '\n');
  t = t.replaceAll(RegExp(r'</\s*(p|div|li|h[1-6]|tr)\s*>', caseSensitive: false), '\n');
  t = t.replaceAll(RegExp(r'<[^>]*>'), '');
  const entities = {'&nbsp;': ' ', '&lt;': '<', '&gt;': '>', '&quot;': '"', '&#39;': "'", '&apos;': "'"};
  entities.forEach((k, v) => t = t.replaceAll(k, v));
  t = t.replaceAll('&amp;', '&');
  t = t.replaceAll(RegExp(r'[ \t]+\n'), '\n').replaceAll(RegExp(r'\n{3,}'), '\n\n');
  return t.trim();
}
