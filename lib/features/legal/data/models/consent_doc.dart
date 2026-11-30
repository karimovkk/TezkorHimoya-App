import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Huquqiy hujjat (oferta, maxfiylik siyosati, qoidalar ...). Matn backend
/// qaytargan tilda va aynan qaytgan ko'rinishda ko'rsatiladi — ilovada
/// tarjima qilinmaydi.
///
/// Web manbasi: `normConsentDoc`, `legalTexts`, `legalCode`
/// (`law/lib/services/backend.ts`).
class ConsentDoc {
  const ConsentDoc({
    required this.id,
    required this.slug,
    required this.aliases,
    required this.version,
    required this.title,
    required this.body,
    required this.language,
    required this.requestedLanguage,
    required this.fallback,
    required this.availableLanguages,
    required this.titleI18n,
    required this.bodyI18n,
    required this.active,
    required this.createdAt,
    this.audience = const [],
    this.acceptanceRequired,
  });

  /// Hujjatlar yuklanmaguncha (yoki yuklab bo'lmasa) ro'yxatdan o'tishda
  /// ko'rsatiladigan bo'sh qator: faqat slug bor, sarlavha ilovaning o'z matni.
  const ConsentDoc.placeholder(this.slug)
    : id = '',
      aliases = const [],
      version = '',
      title = '',
      body = '',
      language = 'uz',
      requestedLanguage = 'uz',
      fallback = false,
      availableLanguages = const [],
      titleI18n = const {},
      bodyI18n = const {},
      active = true,
      createdAt = '',
      audience = const [],
      acceptanceRequired = null;

  final String id;

  /// Kanonik slug: `user_offer`, `privacy`, `platform_rules`, ...
  final String slug;

  /// Backend qabul qiladigan boshqa nomlar (`terms` → `user_offer`).
  final List<String> aliases;
  final String version;
  final String title;

  /// To'liq matn faqat `/legal/consents/{id}` va `/by-slug/{slug}` da keladi;
  /// ro'yxatda bo'sh.
  final String body;

  /// Sarlavha va matn haqiqatan qaysi tilda (`uz` | `ru` | `en`).
  final String language;

  /// So'ralgan til.
  final String requestedLanguage;

  /// So'ralgan tarjima e'lon qilinmagan — bu o'zbekcha asl matn.
  final bool fallback;

  /// Sarlavhasi ham, matni ham bor tillar.
  final List<String> availableLanguages;
  final Map<String, String> titleI18n;
  final Map<String, String> bodyI18n;
  final bool active;

  /// `created_at` / `published_at` / `updated_at` (xom matn; tartiblash va ko'rsatish uchun).
  final String createdAt;

  /// Kim uchun (2026-11-23 dan backend to'ldiradi): backend rollari —
  /// `client`, `yurist`, `advokat`, `advokat_tashkiloti` (kichik harflarda).
  /// Bo'sh — eski backend yoki hech kimga (masalan, har buyurtmada alohida
  /// imzolanadigan shablon); qaysi biri ekanini `ConsentRules` ro'yxatning
  /// o'zidan aniqlaydi.
  final List<String> audience;

  /// Qabul qilish majburiymi (`acceptance_required`). null — maydon kelmadi.
  final bool? acceptanceRequired;

  bool get isPlaceholder => id.isEmpty;

  DateTime? get createdAtDate => dateOf(createdAt);

  /// [lang] — so'ralgan til (`uz` | `ru` | `en`).
  factory ConsentDoc.fromJson(Map<String, dynamic> d, {String lang = 'uz'}) {
    final titleI18n = _texts(d['title_i18n'], d['title_json']);
    final bodyI18n = _texts(d['body_i18n'], d['body_json']);
    final plainTitle = _text(d['title']).trim();
    final plainBody = _text(d['body']);
    final sent = legalCode(str(d['language']));
    // `language` maydoni paydo bo'lishidan oldin oddiy matn doim o'zbekcha edi.
    var language = sent.isNotEmpty ? sent : 'uz';
    var title = plainTitle;
    var body = plainBody;
    if (title.isEmpty) {
      final from = titleI18n.containsKey(lang)
          ? lang
          : titleI18n.containsKey('uz')
          ? 'uz'
          : '';
      title = from.isNotEmpty ? titleI18n[from]! : _text(d['name']);
      if (from.isNotEmpty) language = from;
    }
    if (body.trim().isEmpty) {
      body = bodyI18n[language] ?? bodyI18n['uz'] ?? _text(pick(d, const ['content', 'text']));
    }
    final requested = legalCode(str(d['requested_language']));
    final requestedLanguage = requested.isNotEmpty ? requested : lang;
    final available = <String>[];
    for (final x in listOf(d['available_languages'])) {
      final c = legalCode(str(x));
      if (c.isNotEmpty && !available.contains(c)) available.add(c);
    }
    final isActive = d['is_active'];
    return ConsentDoc(
      id: str(pick(d, const ['id', 'consent_id', 'document_id'])).trim(),
      slug: str(pick(d, const ['slug', 'type', 'code'])).trim().toLowerCase(),
      aliases: [
        for (final a in listOf(d['aliases']))
          if (str(a).trim().isNotEmpty) str(a).trim().toLowerCase(),
      ],
      version: str(pick(d, const ['version', 'version_label'])).trim(),
      title: title,
      body: body,
      language: language,
      requestedLanguage: requestedLanguage,
      fallback: d['translation_fallback'] == true || language != requestedLanguage,
      availableLanguages: available.isNotEmpty
          ? available
          : [
              for (final l in const ['uz', 'ru', 'en'])
                if (titleI18n.containsKey(l) && bodyI18n.containsKey(l)) l,
            ],
      titleI18n: titleI18n,
      bodyI18n: bodyI18n,
      active: !(isActive == false || isActive == 'false' || isActive == 0 || d['active'] == false),
      createdAt: str(pick(d, const ['created_at', 'published_at', 'updated_at'])).trim(),
      audience: [
        for (final a in listOf(d['audience']))
          if (str(a).trim().isNotEmpty) str(a).trim().toLowerCase(),
      ],
      acceptanceRequired: d['acceptance_required'] is bool ? d['acceptance_required'] as bool : null,
    );
  }

  /// Til kodi: `ru*` → `ru`, `en*` → `en`, `uz*` → `uz`, boshqasi → ''.
  static String legalCode(String key) {
    final l = key.trim().toLowerCase();
    if (l.startsWith('ru')) return 'ru';
    if (l.startsWith('en')) return 'en';
    if (l.startsWith('uz')) return 'uz';
    return '';
  }

  /// `{uz, ru, en}`: avval `*_i18n`, eski `*_json` (`uz_latn`, `uz_cyrl`
  /// kalitlari) faqat yo'q tilni to'ldiradi. Yo'q kalit — tarjima e'lon
  /// qilinmagan, xato emas.
  static Map<String, String> _texts(Object? primary, Object? legacy) {
    final out = <String, String>{};
    for (final src in [dict(primary), dict(legacy)]) {
      for (final e in src.entries) {
        final lang = legalCode(e.key);
        final text = _text(e.value).trim();
        if (lang.isNotEmpty && text.isNotEmpty && !out.containsKey(lang)) out[lang] = text;
      }
    }
    return out;
  }

  /// Faqat matn (Map yoki ro'yxat "[object]" bo'lib chiqmasin).
  static String _text(Object? v) => v is String ? v : (v is num ? '$v' : '');
}
