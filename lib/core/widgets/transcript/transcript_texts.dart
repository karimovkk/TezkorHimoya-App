import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/transcripts/call_transcript.dart' show CallTranscriptBlock;
import 'package:tezkor_himoya_app/core/transcripts/transcript.dart' show TranscriptFailure;

/// `failed` sababi (§4.7) foydalanuvchi tilida.
String transcriptFailureText(AppLocalizations l, TranscriptFailure f) => switch (f) {
  TranscriptFailure.unreadable => l.transcriptErrUnreadable,
  TranscriptFailure.tooLong => l.transcriptErrTooLong,
  TranscriptFailure.missing => l.transcriptErrMissing,
  TranscriptFailure.stale => l.transcriptErrStale,
  TranscriptFailure.busy => l.transcriptErrBusy,
  TranscriptFailure.failed => l.transcriptErrFailed,
};

/// Qo'ng'iroq matnini so'rab bo'lmasligi — sarlavha (409 / 403 / 404).
String callTranscriptBlockTitle(AppLocalizations l, CallTranscriptBlock b) => switch (b) {
  CallTranscriptBlock.recordingInProgress => l.transcriptBlockInProgressTitle,
  CallTranscriptBlock.notStored => l.transcriptBlockNotStoredTitle,
  CallTranscriptBlock.forbidden || CallTranscriptBlock.notParticipant => l.transcriptBlockDeniedTitle,
  CallTranscriptBlock.notFound => l.transcriptBlockNotFoundTitle,
};

/// Qo'ng'iroq matnini so'rab bo'lmasligi sababi — izoh (null — sarlavhaning o'zi yetadi).
String? callTranscriptBlockText(AppLocalizations l, CallTranscriptBlock b) => switch (b) {
  CallTranscriptBlock.recordingInProgress => l.transcriptErrInProgress,
  CallTranscriptBlock.notStored => l.transcriptErrNotStored,
  CallTranscriptBlock.forbidden => l.transcriptErrForbidden,
  CallTranscriptBlock.notParticipant => l.transcriptErrNotParticipant,
  CallTranscriptBlock.notFound => null,
};

/// Matn yozuvi nomi (`uz_latn`, `uz_cyrl`, `ru`); noma'lum — null.
String? transcriptLangName(AppLocalizations l, String lang) => switch (lang.trim().toLowerCase()) {
  'uz' || 'uz_latn' => l.transcriptLangNameUz,
  'uz_cyrl' => l.transcriptLangNameUzCyrl,
  'ru' => l.transcriptLangNameRu,
  _ => null,
};

/// Vaqt: "0:04", "12:30", soatdan oshsa — "1:02:03".
String transcriptClock(double seconds) {
  final total = seconds.isFinite && seconds > 0 ? seconds.floor() : 0;
  final h = total ~/ 3600;
  final m = (total % 3600) ~/ 60;
  final s = (total % 60).toString().padLeft(2, '0');
  return h > 0 ? '$h:${m.toString().padLeft(2, '0')}:$s' : '$m:$s';
}
