import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/business_hours.dart';
import '../data/support_repository.dart';

/// Qo'ng'iroq markazi ish vaqti (`GET /calendar/business-hours`, web
/// `BusinessHoursBadge`). Hech qachon xato bermaydi: o'qib bo'lmasa
/// (401/403/404/tarmoq) — mahalliy jadval (Du–Sha, 09:00–19:00).
final businessHoursProvider = FutureProvider.autoDispose<BusinessHours>((ref) async {
  try {
    return await ref.read(supportRepositoryProvider).businessHours();
  } catch (_) {
    return BusinessHours.fallback;
  }
});
