import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/scanner/saved_scan.dart';
import 'package:tezkor_himoya_app/core/scanner/scans_store.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';

/// Shu hisobning telefondagi skanerlari ("Skanerlarim" ombori — [scansStoreProvider]), eng yangisi birinchi.
/// "Fayllar" bo'limidagi "Skanerlangan hujjatlar" papkasi uchun (2026-11-23, egasi: "skanerlangan hujjat
/// fayllar bo'limida ham bo'lishi kerak"). Sahifa har ochilganda qayta o'qiladi (autoDispose); tarmoqqa hech
/// narsa so'ralmaydi. O'qib bo'lmasa — bo'sh ro'yxat (papka baribir ko'rinadi).
final localScansProvider = FutureProvider.autoDispose<List<SavedScan>>((ref) async {
  final userId = ref.watch(sessionProvider.select((s) => s.user?.id ?? ''));
  if (userId.isEmpty) return const [];
  try {
    return await ref.read(scansStoreProvider).list(userId);
  } catch (_) {
    return const [];
  }
});
