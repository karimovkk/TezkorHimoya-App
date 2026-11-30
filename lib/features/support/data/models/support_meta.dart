import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// `GET /support/meta` dagi bitta variant (kategoriya yoki muhimlik).
class SupportMetaOption {
  const SupportMetaOption({required this.key, this.label = ''});

  /// Matn (`"account"`) yoki obyekt (`{key|value|id, label|title|name}`).
  static SupportMetaOption? tryParse(Object? v) {
    if (v is String) {
      final key = v.trim();
      return key.isEmpty ? null : SupportMetaOption(key: key);
    }
    if (v is! Map) return null;
    final o = dict(v);
    final key = str(pickDefined(o, const ['key', 'value', 'id'])).trim();
    if (key.isEmpty) return null;
    return SupportMetaOption(key: key, label: str(pickDefined(o, const ['label', 'title', 'name'])).trim());
  }

  final String key;

  /// Server yorlig'i (o'zbekcha bo'lishi mumkin). Ilova o'z tarjimasini
  /// afzal ko'radi, yorliq faqat noma'lum kalit uchun.
  final String label;
}

/// Murojaat sozlamalari: kategoriyalar, muhimlik darajalari va holatlar.
///
/// Web: `law/lib/services/support.ts` → `loadSupportMeta`. Javobda ro'yxat
/// bo'lmasa (yoki so'rov xato bo'lsa) — [SupportMeta.fallback].
class SupportMeta {
  const SupportMeta({required this.categories, required this.priorities, required this.statuses, this.loaded = false});

  factory SupportMeta.fromJson(Object? body) {
    final d = dict(body);
    List<SupportMetaOption> options(Object? v) =>
        listOf(v).map(SupportMetaOption.tryParse).whereType<SupportMetaOption>().toList();
    final categories = options(d['categories']);
    final priorities = options(d['priorities']);
    final statuses = options(d['statuses']).map((o) => o.key).toList();
    return SupportMeta(
      categories: categories.isNotEmpty ? categories : fallback.categories,
      priorities: priorities.isNotEmpty ? priorities : fallback.priorities,
      statuses: statuses.isNotEmpty ? statuses : fallback.statuses,
      loaded: true,
    );
  }

  /// Web `SUPPORT_CATEGORIES` (hisob-kitob mavzularisiz — [hiddenCategory]).
  static const categoryKeys = ['general', 'marketplace', 'documents', 'urgent_advokat', 'account', 'technical'];

  /// Web `SUPPORT_PRIORITIES`.
  static const priorityKeys = ['low', 'normal', 'high', 'urgent'];

  /// Web `SUPPORT_STATUSES` (faol + yakunlangan).
  static const statusKeys = [
    'ai_handling',
    'waiting_operator',
    'claimed',
    'transferred',
    'waiting_client_confirm',
    'reopened',
    'closed',
    'resolved',
    'cancelled',
  ];

  static const fallback = SupportMeta(
    categories: [
      SupportMetaOption(key: 'general'),
      SupportMetaOption(key: 'marketplace'),
      SupportMetaOption(key: 'documents'),
      SupportMetaOption(key: 'urgent_advokat'),
      SupportMetaOption(key: 'account'),
      SupportMetaOption(key: 'technical'),
    ],
    priorities: [
      SupportMetaOption(key: 'low'),
      SupportMetaOption(key: 'normal'),
      SupportMetaOption(key: 'high'),
      SupportMetaOption(key: 'urgent'),
    ],
    statuses: statusKeys,
  );

  final List<SupportMetaOption> categories;
  final List<SupportMetaOption> priorities;
  final List<String> statuses;

  /// Hisob-kitobga oid mavzu (backend kalitlari bo'yicha): ilovada tanlanmaydi
  /// va ko'rsatilmaydi — bunday murojaat "Umumiy" deb yoziladi.
  static bool hiddenCategory(String key) => _hidden.hasMatch(key.toLowerCase());

  static final _hidden = RegExp(r'pay|subscri|billing|refund|tarif|plan|invoice|wallet|balance|purchase|money');

  /// Serverdan o'qildi (false — zaxira ro'yxat).
  final bool loaded;

  /// Kalitning server yorlig'i ('' — yo'q).
  String categoryLabel(String key) {
    for (final o in categories) {
      if (o.key == key) return o.label;
    }
    return '';
  }
}
