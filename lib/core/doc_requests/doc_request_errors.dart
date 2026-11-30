import 'dart:io' show FileSystemException;

import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/core/utils/error_text.dart';

import 'doc_scanner.dart';

/// Qaysi amalning xatosi.
enum DocRequestOp { list, create, fulfil, open }

/// Bo'limning o'z xato matni ([errorText] dan oldin); null — umumiy matn
/// (`errorText`), '' — ko'rsatilmaydi (foydalanuvchi bekor qildi).
///
/// - Hammasi: internet yo'q → `commonOffline`; kontakt → `commonContactBlocked`;
///   429 → "Juda ko'p urinish. N soniyadan keyin…".
/// - Yaratish: 403 → "faqat tasdiqlangan advokat va yuristlarga"; 404 yoki
///   mijoz maydonidagi 422 → "Bu mijozga so'rov yuborib bo'lmaydi".
/// - Yuborish: 404 → "So'rov topilmadi"; 409 → "allaqachon yuborilgan";
///   413 → advokat joyi to'lgan (`quota_bytes`) yoki "N MB dan katta bo'lmasin";
///   415 → turi; 422 → fayl buzilgan; 403 → imkoniyat ishlamayapti.
/// - Skaner: `unavailable` → skaner yo'q; `busy` → '' (e'tiborsiz); kamera
///   ruxsati yo'q (`camera_denied` — sozlamalarda yoqiladi, `camera_restricted`)
///   va Android'da skaner moduli yuklanmagan (`network`) — o'z matni; qolgani →
///   "Skanerni ochib bo'lmadi".
String? docRequestErrorOf(AppLocalizations l, Object? e, {required DocRequestOp op, int maxMb = 50}) {
  if (e is DocScanException) {
    return switch (e.code) {
      'unavailable' => l.docRequestsErrNoScanner,
      'busy' => '',
      'camera_denied' => l.scannerCameraShort,
      'camera_restricted' => l.scannerCameraRestricted,
      'network' => l.scannerNetwork,
      _ => l.docRequestsErrScanner,
    };
  }
  // Tanlangan fayl telefonda yo'qolgan yoki o'qilmaydi (vaqtinchalik papka tozalangan).
  if (e is FileSystemException) return l.docRequestsErrBroken;
  if (e is! ApiError) return null;
  if (e.isAborted) return '';
  if (e.isNetwork) return l.commonOffline;
  if (e.errorCode == 'platform_contact_blocked') return l.commonContactBlocked;
  if (e.status == 429) return l.docRequestsErrTooMany(e.retryAfterSec(30));
  switch (op) {
    case DocRequestOp.create:
      if (e.status == 403) return l.docRequestsErrSellerOnly;
      if (e.status == 404) return l.docRequestsClientUnavailable;
      if (e.status == 422 && (e.fieldErrors.containsKey('client_user_id') || e.errorCode.contains('client'))) {
        return l.docRequestsClientUnavailable;
      }
    case DocRequestOp.fulfil:
      switch (e.status) {
        case 403:
          return l.docRequestsUnavailable;
        case 404:
          return l.docRequestsErrGone;
        case 409:
          return l.docRequestsErrAlreadySent;
        case 413:
          return _isQuota(e) ? l.docRequestsErrQuota : l.docRequestsErrTooBig(maxMb);
        case 415:
          return l.docRequestsErrType;
        case 422:
          return l.docRequestsErrBroken;
      }
    case DocRequestOp.open:
      if (e.status == 403 || e.status == 404 || e.status == 410) return l.docRequestsOpenFailed;
    case DocRequestOp.list:
      if (e.status == 403 || e.status == 404 || e.status == 405) return l.docRequestsUnavailable;
  }
  return null;
}

/// Ko'rsatiladigan matn: [docRequestErrorOf], bo'lmasa umumiy [errorText].
String docRequestErrorText(BuildContext context, Object? e, {required DocRequestOp op, int maxMb = 50}) =>
    docRequestErrorOf(AppLocalizations.of(context), e, op: op, maxMb: maxMb) ?? errorText(context, e);

/// 413: hajm emas, advokatning umumiy joyi to'lgan (`quota_bytes`/`used_bytes`).
bool _isQuota(ApiError e) {
  final d = dict(e.data['detail']);
  return e.errorCode.contains('quota') ||
      e.data.containsKey('quota_bytes') ||
      d.containsKey('quota_bytes') ||
      e.data.containsKey('used_bytes') ||
      d.containsKey('used_bytes');
}
