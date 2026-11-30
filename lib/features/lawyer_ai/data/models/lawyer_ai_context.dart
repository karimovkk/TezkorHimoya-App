import 'package:tezkor_himoya_app/core/session/lawyer_ai_access.dart';

/// TH AI ishi turi (web `CopilotEntityType`): savol shu ish haqida bo'ladi,
/// ish ma'lumotini backend o'zi yuklaydi (ilova faqat tur va id ni beradi).
enum LawyerAiEntityType {
  /// Marketplace buyurtmasi.
  serviceOrder('service_order'),

  /// "Mening ishlarim"dagi ish.
  legalCase('legal_case'),

  /// Mijoz bilan maxfiy chat (hujjat so'rovi ham — uning chati orqali).
  secureChat('secure_chat');

  const LawyerAiEntityType(this.wire);

  /// Backend nomi.
  final String wire;

  /// Web taxalluslari (`copilotEntityType`): `order`, `case`, `chat` …;
  /// noma'lum — null.
  static LawyerAiEntityType? tryParse(String raw) => _aliases[raw.trim().toLowerCase()];

  static const _aliases = {
    'service_order': serviceOrder,
    'marketplace_order': serviceOrder,
    'order': serviceOrder,
    'legal_case': legalCase,
    'case': legalCase,
    'secure_chat': secureChat,
    'chat': secureChat,
    'chat_room': secureChat,
  };
}

/// TH AI ochilgan sahifa (web `COPILOT_LAWYER_SURFACES`): tayyor savollar va
/// `current_page.page_id` shunga bog'liq.
enum LawyerAiSurface {
  dashboard('lawyer_dashboard'),
  workDetail('lawyer_work_detail'),
  caseDetail('lawyer_case_detail'),
  chat('lawyer_chat'),
  documentRequest('lawyer_document_request'),
  editor('lawyer_editor'),
  meeting('lawyer_meeting'),
  checklist('lawyer_checklist'),
  workQueue('lawyer_work_queue');

  const LawyerAiSurface(this.wire);

  final String wire;

  /// Noma'lum (yoki mijoz sahifasi) — null.
  static LawyerAiSurface? tryParse(String raw) {
    final s = raw.trim();
    for (final v in values) {
      if (v.wire == s) return v;
    }
    return null;
  }
}

/// Savol bog'langan ish: tur va id.
class LawyerAiEntity {
  const LawyerAiEntity(this.type, this.id);

  final LawyerAiEntityType type;
  final String id;

  /// Suhbat kaliti (web `copilotEntityKey`): `service_order:o-1`.
  String get key => '${type.wire}:$id';

  /// [key] dan qaytadan; noto'g'ri kalit — null.
  static LawyerAiEntity? fromKey(String key) {
    final i = key.indexOf(':');
    if (i <= 0 || i == key.length - 1) return null;
    final type = LawyerAiEntityType.tryParse(key.substring(0, i));
    return type == null ? null : LawyerAiEntity(type, key.substring(i + 1));
  }

  @override
  bool operator ==(Object other) => other is LawyerAiEntity && other.type == type && other.id == id;

  @override
  int get hashCode => Object.hash(type, id);
}

/// TH AI qaysi sahifadan va qaysi ish bilan ochilgani (2026-11-23, web
/// `openCopilot({surface, entity, title, context})`): havoladan
/// ([LawyerAiContext.fromQuery] — `/s/ai?page=&entity=&id=&room=&title=&c_*=`)
/// yoki testlarda to'g'ridan-to'g'ri.
///
/// Xavfsizlik (web `sanitizeCopilotContext`): sahifa kontekstida ko'pi bilan
/// 12 kalit, kalit — lotin harfi bilan boshlanadi, maxfiy nomlar (`phone`,
/// `token`, `passport`, `message` …) tashlanadi, matn 160 belgigacha.
class LawyerAiContext {
  const LawyerAiContext({
    this.surface = LawyerAiSurface.dashboard,
    this.entity,
    this.roomId = '',
    this.title = '',
    this.page = const {},
  });

  /// Bosh sahifa (kontekstsiz).
  static const home = LawyerAiContext();

  final LawyerAiSurface surface;
  final LawyerAiEntity? entity;

  /// Chat xonasi (`room_id`) — faqat [LawyerAiEntityType.secureChat] ishida.
  final String roomId;

  /// Kontekst nomi: sarlavhadagi belgi va `current_page.title`
  /// ("ISH-20261121-0042 · Ijara shartnomasi"); bo'sh — sahifa nomi.
  final String title;

  /// Sahifa holati (`current_page.context`): `work_id`, `status` …
  final Map<String, Object> page;

  /// Suhbat kaliti: ish bo'yicha (bir ishga bitta suhbat), ishsiz — `none`.
  String get key => entity?.key ?? 'none';

  /// Shu sahifa, lekin ishsiz ("Kontekstni uzish"dan keyin).
  LawyerAiContext get detached => entity == null ? this : LawyerAiContext(surface: surface, title: title, page: page);

  /// Havola parametrlari ([LawyerAiLink]) → kontekst. Noma'lum sahifa —
  /// bosh sahifa; noma'lum tur yoki bo'sh id — ishsiz.
  factory LawyerAiContext.fromQuery(Map<String, String> q) {
    final surface = LawyerAiSurface.tryParse(q[LawyerAiLink.page] ?? '') ?? LawyerAiSurface.dashboard;
    final type = LawyerAiEntityType.tryParse(q[LawyerAiLink.entity] ?? '');
    final room = clip(q[LawyerAiLink.room] ?? '', 128);
    var id = clip(q[LawyerAiLink.id] ?? '', 128);
    if (type == LawyerAiEntityType.secureChat && id.isEmpty) id = room;
    final entity = type == null || id.isEmpty ? null : LawyerAiEntity(type, id);
    final raw = <String, Object>{
      for (final e in q.entries)
        if (e.key.startsWith(LawyerAiLink.contextPrefix) && e.key.length > LawyerAiLink.contextPrefix.length)
          e.key.substring(LawyerAiLink.contextPrefix.length): _typed(e.value),
    };
    return LawyerAiContext(
      surface: surface,
      entity: entity,
      roomId: entity?.type == LawyerAiEntityType.secureChat ? (room.isNotEmpty ? room : entity!.id) : '',
      title: clip(q[LawyerAiLink.title] ?? '', 140),
      page: sanitize(raw),
    );
  }

  /// Havoladagi qiymat: butun son va `true`/`false` — o'z turida.
  static Object _typed(String v) {
    if (v == 'true') return true;
    if (v == 'false') return false;
    if (RegExp(r'^-?\d{1,15}$').hasMatch(v)) return int.parse(v);
    return v;
  }

  /// Bo'shliqlar bittaga, [n] belgigacha.
  static String clip(String v, int n) {
    final s = v.replaceAll(RegExp(r'\s+'), ' ').trim();
    return s.length > n ? s.substring(0, n) : s;
  }

  static final _key = RegExp(r'^[A-Za-z][A-Za-z0-9_]*$');
  static final _sensitivePart = RegExp('token|secret|passw|cookie|bearer', caseSensitive: false);
  static const _sensitiveSeg = {
    'auth',
    'authorization',
    'session',
    'phone',
    'tel',
    'email',
    'mail',
    'passport',
    'pinfl',
    'inn',
    'card',
    'iban',
    'address',
    'history',
    'messages',
    'message',
    'json',
    'body',
    'payload',
  };

  static bool _sensitive(String key) =>
      _sensitivePart.hasMatch(key) || key.toLowerCase().split(RegExp('_+')).any(_sensitiveSeg.contains);

  /// Web `sanitizeCopilotContext`: ko'pi bilan 12 ta xavfsiz kalit; matn,
  /// chekli son yoki mantiqiy qiymat.
  static Map<String, Object> sanitize(Map<String, Object?> v) {
    final out = <String, Object>{};
    for (final e in v.entries) {
      if (out.length >= 12) break;
      final key = e.key.trim().length > 40 ? e.key.trim().substring(0, 40) : e.key.trim();
      if (!_key.hasMatch(key) || _sensitive(key)) continue;
      final x = e.value;
      if (x is String) {
        final s = clip(x, 160);
        if (s.isNotEmpty) out[key] = s;
      } else if (x is num && x.isFinite) {
        out[key] = x;
      } else if (x is bool) {
        out[key] = x;
      }
    }
    return out;
  }
}
