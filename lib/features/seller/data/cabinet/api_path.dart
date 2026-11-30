import 'package:tezkor_himoya_app/core/config/env.dart';

/// Server bergan yuklab olish havolasini xavfsiz API yo'liga aylantiradi.
///
/// Bearer token faqat shu backendga yuboriladi: nisbiy yo'l (`/...`) yoki
/// aynan [Env.apiBase] dagi https havola qabul qilinadi, boshqasi bo'lsa
/// [fallback] ishlatiladi.
String apiPathOf(String url, String fallback) {
  final u = url.trim();
  if (u.isEmpty) return fallback;
  if (u.startsWith('/') && !u.startsWith('//')) return u;
  final base = Uri.tryParse(Env.apiBase);
  final parsed = Uri.tryParse(u);
  if (base != null &&
      parsed != null &&
      parsed.scheme == 'https' &&
      parsed.host == base.host &&
      parsed.port == base.port &&
      parsed.path.startsWith('/')) {
    return parsed.hasQuery ? '${parsed.path}?${parsed.query}' : parsed.path;
  }
  return fallback;
}
