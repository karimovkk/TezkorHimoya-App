/// Kontakt ma'lumotlarini aniqlash (telefon, e-pochta, havola, @username,
/// messenjer). Mijoz va advokat o'rtasidagi matnlarda kontakt almashish
/// platforma tomonidan taqiqlangan; backend oxirgi so'zni aytadi
/// (`platform_contact_blocked`), bu esa yozish paytida ogohlantiradi.
///
/// Web manbasi: `law/lib/contactGuard.ts`, `law/lib/chatFilter.ts`,
/// `law/lib/contactWire.ts`.
library;

enum ContactKind { phone, email, link, username, messenger }

class ContactHit {
  const ContactHit(this.kind, this.text);
  final ContactKind kind;
  final String text;
}

final _email = RegExp(r'[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}');
final _url = RegExp(r'\b(?:https?://|www\.)\S+', caseSensitive: false);
final _domain = RegExp(
  r'\b[a-z0-9][a-z0-9-]{0,62}\.(?:uz|com|ru|me|org|net|io|info|biz|co|su|kz|tj|kg|app|site|online|link|pro|ly|gg|to)\b(?:/\S*)?',
  caseSensitive: false,
);
final _username = RegExp(r'(^|[^A-Za-z0-9_.@])@([A-Za-z][A-Za-z0-9_.]{3,31})');
final _messenger = RegExp(
  r'(?<![\p{L}\p{N}])(telegram\p{L}*|tg|whats\s?app\p{L}*|viber\p{L}*|imo|signal|instagram\p{L}*|insta|facebook|fb|wechat|skype|botim|телеграм\p{L}*|вайбер\p{L}*|ватсап\p{L}*|инстаграм\p{L}*)(\s*[:=]\s*|\s*[—–-]\s*|\s+)(@?[A-Za-z0-9_.+]{3,})',
  caseSensitive: false,
  unicode: true,
);
final _digitRun = RegExp(r'\+?\(?\d[\d\s().\-–]{6,}\d');
final _citable = RegExp(
  r'^(?:https?://)?(?:www\.)?(?:[a-z0-9-]+\.)*(?:lex\.uz|gov\.uz|adliya\.uz|sud\.uz|norma\.uz|parliament\.gov\.uz|president\.uz)(?:/\S*)?$',
  caseSensitive: false,
);
const _uzCodes = {
  '20', '33', '50', '55', '61', '62', '65', '66', '67', '69', '70', '71', '72', '73', '74',
  '75', '76', '77', '78', '79', '88', '90', '91', '93', '94', '95', '97', '98', '99',
};
final _trailingPunct = RegExp(r'[.,;:!?)]+$');

/// Chatda ruxsat etilgan havolalar (Zoom va ilova ichidagi qo'ng'iroq havolasi).
final _allowedLink = RegExp(r'zoom\.us|zoom\.com', caseSensitive: false);
final callLinkPattern = RegExp(
  r'(https?://(?:[a-z0-9-]+\.)?zoom\.(?:us|com)/\S+|/secure-chats/\S+/join)',
  caseSensitive: false,
);

bool _phoneLike(String run) {
  final digits = run.replaceAll(RegExp(r'\D'), '');
  if (digits.length < 9 || digits.length > 15) return false;
  if (run.trim().startsWith('+')) return digits.length >= 10;
  if (digits.startsWith('998') && digits.length == 12) return true;
  if (digits.length == 9 && _uzCodes.contains(digits.substring(0, 2))) return true;
  return digits.startsWith('8') && digits.length == 10 && _uzCodes.contains(digits.substring(1, 3));
}

/// Matndagi barcha kontaktlar.
List<ContactHit> findContacts(String text) {
  if (text.isEmpty) return const [];
  final hits = <ContactHit>[];
  final seen = <String>{};
  void add(ContactKind kind, String raw) {
    final t = raw.trim();
    if (t.isEmpty) return;
    if (kind == ContactKind.link && _citable.hasMatch(t)) return;
    final low = t.toLowerCase();
    if (hits.any((h) => h.text.toLowerCase().contains(low))) return;
    hits.removeWhere((h) => low.contains(h.text.toLowerCase()));
    final key = '${kind.name}|$low';
    if (seen.add(key)) hits.add(ContactHit(kind, t));
  }

  var rest = text;
  for (final m in _email.allMatches(text)) {
    add(ContactKind.email, m.group(0)!);
    rest = rest.replaceFirst(m.group(0)!, ' ');
  }
  for (final m in _url.allMatches(rest)) {
    add(ContactKind.link, m.group(0)!.replaceAll(_trailingPunct, ''));
  }
  for (final m in _domain.allMatches(rest)) {
    add(ContactKind.link, m.group(0)!.replaceAll(_trailingPunct, ''));
  }
  for (final m in _username.allMatches(rest)) {
    add(ContactKind.username, '@${m.group(2)}');
  }
  for (final m in _messenger.allMatches(rest)) {
    final sep = m.group(2) ?? '';
    final handle = m.group(3) ?? '';
    if (RegExp('[:=]').hasMatch(sep) || RegExp(r'[\d@_.]').hasMatch(handle)) {
      add(ContactKind.messenger, m.group(0)!);
    }
  }
  for (final m in _digitRun.allMatches(rest)) {
    if (_phoneLike(m.group(0)!)) add(ContactKind.phone, m.group(0)!);
  }
  return hits;
}

bool hasContactDetails(String text) => findContacts(text).isNotEmpty;

/// Chat xabaridagi kontaktlar (Zoom va qo'ng'iroq havolalari bundan mustasno).
List<ContactHit> chatContacts(String text) => findContacts(text)
    .where((h) => !(h.kind == ContactKind.link &&
        (_allowedLink.hasMatch(h.text) || callLinkPattern.hasMatch(h.text))))
    .toList();

/// Ko'rsatishda kontaktlarni `•••` bilan yashiradi.
String maskContacts(String text) {
  var out = text;
  for (final h in chatContacts(text)) {
    out = out.split(h.text).join('•••');
  }
  return out;
}

/// Mijoz ↔ advokat matnini yuboradigan yo'llar (`law/lib/contactWire.ts`).
final _peerText = <RegExp>[
  RegExp(r'^/secure-chats/[^/]+/messages(/upload)?$'),
  RegExp(r'^/orders$'),
  RegExp(r'^/orders/[^/]+/(status|decline)$'),
  RegExp(
      r'^/marketplace/(orders|me/orders)/[^/]+/(checklist|complete|rating|cancellation-review|cancellation-request|second-opinion)(/.*)?$'),
  RegExp(r'^/urgent-advokat/requests(/[^/]+)?$'),
  RegExp(r'^/document-requests/[^/]+/(lawyer-review|messages|comments)$'),
  RegExp(r'^/document-services/review-existing/request$'),
  // Advokat mijozdan hujjat so'raydi (`message`; `title` — sahifaning o'zida tekshiriladi).
  RegExp(r'^/workspace/document-requests$'),
  RegExp(r'^/second-opinion(s)?(/.*)?$'),
];

/// Matn emas, mashina qiymati saqlaydigan maydonlar.
final _machineKey = RegExp(
  r'(^|_)(id|ids|url|urls|code|key|status|type|kind|channel|provider|currency|speed|urgency|mode|stage|source|locale|lang|language|mime_type|file_name|filename|title|at|date)$',
  caseSensitive: false,
);
final _uuidish = RegExp(r'^[0-9a-f-]{20,}$', caseSensitive: false);

void _texts(Object? v, String key, List<String> out) {
  if (v is String) {
    if (!_machineKey.hasMatch(key) && !_uuidish.hasMatch(v.trim())) out.add(v);
  } else if (v is List) {
    for (final x in v) {
      _texts(x, key, out);
    }
  } else if (v is Map) {
    v.forEach((k, x) => _texts(x, '$k', out));
  }
}

/// So'rov yuborilishidan oldingi tekshiruv: kontakt topilsa, uning turlari,
/// aks holda bo'sh ro'yxat. [fields] — multipart matn maydonlari.
List<ContactKind> contactKindsInRequest(String method, String path, {Object? body, Map<String, String>? fields}) {
  final m = method.toUpperCase();
  if (m == 'GET' || m == 'HEAD' || m == 'DELETE') return const [];
  final bare = path.replaceFirst(RegExp(r'^https?://[^/]+', caseSensitive: false), '').replaceFirst(RegExp(r'\?.*$'), '');
  if (!_peerText.any((re) => re.hasMatch(bare))) return const [];
  final values = <String>[];
  if (body != null) _texts(body, '', values);
  fields?.forEach((k, v) {
    if (!_machineKey.hasMatch(k)) values.add(v);
  });
  final kinds = <ContactKind>{};
  for (final v in values) {
    for (final h in chatContacts(v)) {
      kinds.add(h.kind);
    }
  }
  return kinds.toList();
}
