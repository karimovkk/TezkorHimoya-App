/// Advokat ishlari modellari uchun kichik JSON yordamchilari (web
/// `marketplace.ts`, `marketRuntime.ts` dagi `firstBool`, `filledDict` kabi).
library;

import 'package:tezkor_himoya_app/core/network/json_read.dart';

/// Birinchi haqiqiy `bool` qiymat (web `firstBool`).
bool? firstBool(List<Object?> values) {
  for (final v in values) {
    if (v is bool) return v;
  }
  return null;
}

/// Birinchi chekli son (bo'sh matn, `bool` va null o'tkazib yuboriladi).
num? firstFinite(List<Object?> values) {
  for (final v in values) {
    if (v == null || v is bool || (v is String && v.isEmpty)) continue;
    final n = numOrNull(v);
    if (n != null) return n;
  }
  return null;
}

/// Bo'sh bo'lmagan Map yoki null (web `filledDict`).
Map<String, dynamic>? filledDict(Object? v) {
  if (v is! Map || v.isEmpty) return null;
  return dict(v);
}

/// Birinchi bo'sh bo'lmagan (trim qilingan) matn; yo'q bo'lsa ''.
String firstText(List<Object?> values) {
  for (final v in values) {
    final s = strOrNull(v);
    if (s != null) return s;
  }
  return '';
}

/// Trim qilingan matn (null → '').
String trimmed(Object? v) => str(v).trim();
