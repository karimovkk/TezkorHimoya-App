/// Server bergan havolalarni xavfsiz backend yo'liga aylantirish.
///
/// Bearer token faqat o'z backendimizga yuboriladi: nisbiy `/…` yo'l yoki
/// aynan `Env.apiBase` domenidagi havola qabul qilinadi.
///
/// Web: `marketActionPath`, `MARKET_ACTION_TAIL`, `uploadPathOf`
/// (`law/lib/services/marketRuntime.ts`).
library;

import 'package:tezkor_himoya_app/core/config/env.dart';

/// Buyurtma amal yo'llarining kutilgan oxiri.
abstract final class WorkActionTail {
  static final start = RegExp(r'/start$');
  static final complete = RegExp(r'^/marketplace/orders/[^/]+/complete-v2$');
  static final cancel = RegExp(r'/cancel$');
  static final cancellationReview = RegExp(r'/cancellation-reviews?$');
  static final checklist = RegExp(r'/checklist$');
}

final _unsafe = RegExp(r'[\\\s]|%2e|%2f|%5c', caseSensitive: false);

/// Buyurtma bergan havola ([url]) faqat `/marketplace/…` yoki
/// `/call-center/…` yo'li bo'lsa va [allow] ga mos kelsa ishlatiladi (domen
/// va so'rov qismi tashlanadi), aks holda [fallback].
String workActionPath(Object? url, String fallback, {RegExp? allow}) {
  final raw = (url is String ? url.trim() : '')
      .replaceFirst(RegExp(r'^https?://[^/]+', caseSensitive: false), '')
      .replaceFirst(RegExp(r'^/api/backend(?=/)'), '');
  if (raw.isEmpty) return fallback;
  final path = raw.split(RegExp('[?#]')).first;
  if (!RegExp(r'^/(marketplace|call-center)/[^/]').hasMatch(path)) return fallback;
  if (path.contains('..') || path.contains('//') || _unsafe.hasMatch(path)) return fallback;
  if (allow != null && !allow.hasMatch(path)) return fallback;
  return path;
}

/// Nisbiy havola yoki API domenidagi to'liq havola → backend yo'li (so'rov
/// qismi bilan). Boshqa domen yoki shubhali yo'l — null.
String? workBackendPath(String url, {String apiBase = Env.apiBase}) {
  final s = url.trim();
  if (s.isEmpty) return null;
  String path;
  if (s.startsWith('/') && !s.startsWith('//')) {
    path = s;
  } else {
    final u = Uri.tryParse(s);
    final base = Uri.tryParse(apiBase);
    if (u == null || base == null || !u.hasScheme) return null;
    final sameOrigin =
        u.scheme.toLowerCase() == base.scheme.toLowerCase() &&
        u.host.toLowerCase() == base.host.toLowerCase() &&
        u.port == base.port;
    if (!sameOrigin || !u.path.startsWith('/')) return null;
    path = u.hasQuery ? '${u.path}?${u.query}' : u.path;
  }
  final bare = path.split(RegExp('[?#]')).first;
  if (bare.startsWith('//') || bare.contains('..') || RegExp(r'[\\\s]').hasMatch(bare)) return null;
  return path.replaceFirst(RegExp(r'^/api/backend(?=/)'), '');
}

/// Server bergan yo'l ([url]) xavfsiz bo'lsa — o'zi, aks holda [fallback].
String workPathOr(String url, String fallback) => workBackendPath(url) ?? fallback;

final _uploadPathRe = RegExp(r'^/[a-z][a-z0-9_-]*(/[A-Za-z0-9._~:@-]+)*/?$');

/// Nazorat ro'yxati dalil fayli uchun yuklash yo'li (web `uploadPathOf`);
/// mos kelmasa ''.
String workUploadPath(Object? url) {
  final raw = (url is String ? url.trim() : '')
      .replaceFirst(RegExp(r'^https?://[^/]+', caseSensitive: false), '')
      .replaceFirst(RegExp(r'^/api/backend(?=/)'), '');
  final path = raw.split(RegExp('[?#]')).first;
  if (path.isEmpty || path.contains('..') || path.contains('//') || _unsafe.hasMatch(path)) return '';
  return _uploadPathRe.hasMatch(path) ? path : '';
}

/// Yo'ldagi segmentni kodlaydi.
String enc(String s) => Uri.encodeComponent(s);
