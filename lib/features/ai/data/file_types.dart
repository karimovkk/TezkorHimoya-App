/// Fayl turi yordamchilari (AI yaratgan shartnoma PDF yoki DOCX bo'lishi mumkin).
///
/// Web manbasi: `law/lib/download.ts` (`mimeFromName`, `extFromMime`).
library;

const _extMime = <String, String>{
  'pdf': 'application/pdf',
  'docx': 'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
  'doc': 'application/msword',
  'xlsx': 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
};

/// Fayl nomidagi kengaytma bo'yicha MIME turi (backend `mime_type` bermasa).
String mimeFromName(String name, [String fallback = 'application/octet-stream']) {
  final dot = name.lastIndexOf('.');
  final ext = dot < 0 ? '' : name.substring(dot + 1).toLowerCase();
  return _extMime[ext] ?? fallback;
}

/// MIME turidan kengaytma (`pdf`, `docx`, ...). Noma'lum bo'lsa ''.
String extFromMime(String mime) {
  final m = mime.trim().toLowerCase();
  for (final e in _extMime.entries) {
    if (e.value == m) return e.key;
  }
  return '';
}
