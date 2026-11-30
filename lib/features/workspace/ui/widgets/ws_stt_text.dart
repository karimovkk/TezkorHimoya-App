import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/voice_note/voice_note_file.dart' show formatVoiceDuration;

/// Matnga o'girish yozuvlari (bitta joyda — karta, oyna va matn sahifasi bir xil).
abstract final class WsSttText {
  /// Xato kodi → foydalanuvchi matni (MOBILE STT §4.7). Hammasini qayta
  /// urinsa bo'ladi; noma'lum kod — umumiy matn (xom kod ko'rsatilmaydi).
  static String failure(AppLocalizations l, String code) => switch (code.trim()) {
    'stt_audio_unreadable' => l.workspaceSttErrUnreadable,
    'stt_audio_too_long' => l.workspaceSttErrTooLong,
    'stt_media_not_found' || 'file_storage_missing' => l.workspaceSttErrMissing,
    'stt_stale' => l.workspaceSttErrStale,
    'stt_busy' => l.workspaceSttErrBusy,
    _ => l.workspaceSttErrFailed,
  };

  /// So'rov xatosi (POST): 403 (oddiy matn) — faqat tasdiqlanganlar uchun,
  /// fayl kodlari — o'z matni; qolgani — umumiy ([fallback], odatda `errorText`).
  static String? requestError(AppLocalizations l, Object? e) {
    if (e is! ApiError) return null;
    return switch (e.errorCode) {
      'file_not_found' => l.workspaceSttFileNotFound,
      'file_access_forbidden' => l.workspaceSttFileForbidden,
      'unsupported_language' || 'audio_file_required' => l.workspaceSttErrFailed,
      _ => e.status == 403 ? l.workspaceSttForbidden : null,
    };
  }

  /// Matn tili (`uz_latn`, `uz_cyrl`, `ru`) — ilova tilida ('' — noma'lum).
  static String langName(AppLocalizations l, String lang) {
    final v = lang.trim().toLowerCase();
    if (v.startsWith('uz')) return l.workspaceSttLangNameUz;
    if (v.startsWith('ru')) return l.workspaceSttLangNameRu;
    return '';
  }

  /// Vaqt belgisi: "0:42", "12:05", "1:02:03".
  static String stamp(double seconds) =>
      formatVoiceDuration(Duration(milliseconds: (seconds.isFinite ? seconds * 1000 : 0).round()));
}
