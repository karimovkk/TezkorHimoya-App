/// Buyurtma bergan amal havolalarini xavfsiz backend yo'liga aylantirish.
///
/// Web: `marketActionPath`, `MARKET_ACTION_TAIL`
/// (`law/lib/services/marketRuntime.ts`).
library;

import 'package:tezkor_himoya_app/core/config/env.dart';

/// Amal yo'llarining kutilgan oxiri.
abstract final class OrderActionTail {
  static final start = RegExp(r'/start$');
  static final complete = RegExp(r'^/marketplace/orders/[^/]+/complete-v2$');
  static final cancel = RegExp(r'/cancel$');
  static final cancellationReview = RegExp(r'/cancellation-reviews?$');
  static final negotiations = RegExp(r'/negotiations$');
  static final checklist = RegExp(r'/checklist$');
  static final secondOpinion = RegExp(r'/second-opinion$');

  /// Web bu ikkisini tekshirmaydi; ilovada ham yo'l oxiri tekshiriladi.
  static final rating = RegExp(r'/rating$');
  static final complaint = RegExp(r'/complaint$');
}

/// Buyurtma bergan havola ([url]) faqat `/marketplace/…` yoki
/// `/call-center/…` yo'li bo'lsa va [allow] ga mos kelsa ishlatiladi
/// (domen olib tashlanadi, so'rov qismi tashlanadi), aks holda [fallback].
String orderActionPath(Object? url, String fallback, {RegExp? allow}) {
  final raw = (url is String ? url.trim() : '')
      .replaceFirst(RegExp(r'^https?://[^/]+', caseSensitive: false), '')
      .replaceFirst(RegExp(r'^/api/backend(?=/)'), '');
  if (raw.isEmpty) return fallback;
  final path = raw.split(RegExp('[?#]')).first;
  if (!RegExp(r'^/(marketplace|call-center)/[^/]').hasMatch(path)) return fallback;
  if (path.contains('..') || path.contains('//') || RegExp(r'[\\\s]|%2e|%2f|%5c', caseSensitive: false).hasMatch(path)) {
    return fallback;
  }
  if (allow != null && !allow.hasMatch(path)) return fallback;
  return path;
}

/// Natija faylining yuklab olish havolasi → backend yo'li (Bearer faqat
/// o'z backendimizga yuboriladi). Nisbiy `/…` yo'l yoki backend domenidagi
/// https havola; boshqasi — null.
String? orderDownloadPath(String url) {
  final s = url.trim();
  if (s.isEmpty) return null;
  String path;
  if (s.startsWith('/')) {
    path = s;
  } else {
    final u = Uri.tryParse(s);
    final base = Uri.tryParse(Env.apiBase);
    if (u == null || base == null || u.scheme != 'https' || u.host != base.host) return null;
    path = u.hasQuery ? '${u.path}?${u.query}' : u.path;
  }
  final bare = path.split(RegExp('[?#]')).first;
  if (bare.startsWith('//') || bare.contains('..') || RegExp(r'[\\\s]').hasMatch(bare)) return null;
  return path.replaceFirst(RegExp(r'^/api/backend(?=/)'), '');
}
