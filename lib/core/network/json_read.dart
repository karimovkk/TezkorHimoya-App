/// Backend JSON'ini xavfsiz o'qish yordamchilari.
///
/// Backend ba'zan bir maydonni turli nom bilan beradi (`access_token` yoki
/// `token`), ro'yxatni `items`, `data` yoki nomli kalit ichida qaytaradi.
/// Modellar `fromJson`'ni shu funksiyalar bilan qo'lda yozadi.
library;

/// Kalitlardan birinchi bo'sh bo'lmagan qiymat.
Object? pick(Map<String, dynamic> j, List<String> keys) {
  for (final k in keys) {
    final v = j[k];
    if (v != null && !(v is String && v.trim().isEmpty)) return v;
  }
  return null;
}

/// JS `??` kabi: birinchi null bo'lmagan qiymat (bo'sh matn ham qiymat).
/// Masalan `filtered_content ?? content` — filtrlangan bo'sh matn xom matnga almashmasin.
Object? pickDefined(Map<String, dynamic> j, List<String> keys) {
  for (final k in keys) {
    final v = j[k];
    if (v != null) return v;
  }
  return null;
}

/// Qiymatni matnga aylantiradi (null → [fallback]).
String str(Object? v, [String fallback = '']) =>
    v == null ? fallback : (v is String ? v : v.toString());

/// Trim qilingan matn; bo'sh bo'lsa null.
String? strOrNull(Object? v) {
  if (v == null) return null;
  final s = (v is String ? v : v.toString()).trim();
  return s.isEmpty ? null : s;
}

/// Raqam (son yoki raqamli matn). O'qib bo'lmasa [fallback].
num numOf(Object? v, [num fallback = 0]) {
  if (v is num) return v.isFinite ? v : fallback;
  if (v is String) return num.tryParse(v.trim()) ?? fallback;
  return fallback;
}

/// Raqam yoki null.
num? numOrNull(Object? v) {
  if (v is num) return v.isFinite ? v : null;
  if (v is String) return num.tryParse(v.trim());
  return null;
}

int intOf(Object? v, [int fallback = 0]) => numOf(v, fallback).round();

int? intOrNull(Object? v) => numOrNull(v)?.round();

/// `true`/`false`, `1`/`0`, `"true"`/`"false"` ni tushunadi.
bool boolOf(Object? v, [bool fallback = false]) {
  if (v is bool) return v;
  if (v is num) return v != 0;
  if (v is String) {
    final s = v.trim().toLowerCase();
    if (s == 'true' || s == '1' || s == 'yes') return true;
    if (s == 'false' || s == '0' || s == 'no') return false;
  }
  return fallback;
}

/// Map yoki bo'sh map.
Map<String, dynamic> dict(Object? v) {
  if (v is Map<String, dynamic>) return v;
  if (v is Map) return v.map((k, x) => MapEntry('$k', x));
  return <String, dynamic>{};
}

/// Ro'yxat yoki bo'sh ro'yxat.
List<dynamic> listOf(Object? v) => v is List ? v : const [];

/// Ro'yxat `items`, `data` yoki nomli kalit ichida kelishi mumkin.
List<dynamic> listFrom(Object? body, List<String> keys) {
  if (body is List) return body;
  final j = dict(body);
  for (final k in keys) {
    if (j[k] is List) return j[k] as List;
  }
  return const [];
}

/// Matnlar ro'yxati: har biri trim qilinadi, bo'shlari tashlanadi.
List<String> strList(Object? v) => listOf(v)
    .map((e) => str(e).trim())
    .where((s) => s.isNotEmpty)
    .toList();

/// Map elementlarini modelga aylantiradi (Map bo'lmaganlari tashlanadi).
List<T> mapList<T>(Object? v, T Function(Map<String, dynamic> j) fromJson) =>
    listOf(v).whereType<Map>().map((m) => fromJson(dict(m))).toList();

/// Server vaqti. Soniyalar (< 1e12) yoki millisekundlar, ISO matn
/// (zonasiz bo'lsa UTC deb o'qiladi). Natija — UTC; ekranda `toLocal()`.
DateTime? dateOf(Object? v) {
  if (v is num) {
    if (!v.isFinite || v <= 0) return null;
    final ms = v < 1e12 ? v * 1000 : v;
    return DateTime.fromMillisecondsSinceEpoch(ms.round(), isUtc: true);
  }
  if (v is! String) return null;
  var s = v.trim();
  if (s.isEmpty) return null;
  if (RegExp(r'^\d+(\.\d+)?$').hasMatch(s)) return dateOf(num.parse(s));
  if (RegExp(r'^\d{4}-\d{2}-\d{2}[ T]\d').hasMatch(s)) {
    s = s.replaceFirst(' ', 'T');
    if (!RegExp(r'([zZ]|[+-]\d{2}:?\d{2})$').hasMatch(s)) s = '${s}Z';
  }
  final t = DateTime.tryParse(s);
  return t?.toUtc();
}
