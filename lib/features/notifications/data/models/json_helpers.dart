import 'dart:convert';

import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// `data` / `meta` obyekt yoki JSON matn ko'rinishida kelishi mumkin.
Map<String, dynamic> parseJsonDict(Object? v) {
  if (v is! String) return dict(v);
  try {
    return dict(jsonDecode(v));
  } catch (_) {
    return {};
  }
}

/// Birinchi bo'sh bo'lmagan MATN (obyekt, son, bayroqlar o'tkazib yuboriladi), trim qilingan.
String firstText(List<Object?> values) {
  for (final v in values) {
    if (v is String && v.trim().isNotEmpty) return v.trim();
  }
  return '';
}

/// Buyurtma holati so'zi ilova uchun: qabul bosqichi so'zlari — `accepted`,
/// operator yopgani — `closed`; boshqasi — o'zi (kichik harfda).
String notificationStatusOf(String raw) {
  final s = raw.trim().toLowerCase();
  if (const {'waiting_payment', 'pending_payment', 'payment_pending', 'full_payment_required', 'paid'}.contains(s)) {
    return 'accepted';
  }
  if (s == 'refund_pending' || s == 'refunded') return 'closed';
  return s;
}
