import 'package:material_ui/material_ui.dart' show IconData;

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/features/calls/logic/recording/call_rec_state.dart';

/// Bir martalik yozib olish xabari matni (qo'ng'iroq ekranidagi qisqa xabar).
/// Ism noma'lum bo'lsa — "Kimdir".
String callRecordingNoticeText(AppLocalizations l, RecNotice n) {
  final name = n.name.trim().isNotEmpty ? n.name.trim() : l.callsSomeone;
  return switch (n.kind) {
    RecNoticeKind.needApprover => l.callRecordingNeedApprover,
    RecNoticeKind.noAnswer => l.callRecordingNoAnswer,
    RecNoticeKind.webClient => l.callRecordingWebClient,
    RecNoticeKind.deniedBy => l.callRecordingDeniedBy(name),
    RecNoticeKind.allowedBy => l.callRecordingAllowedBy(name),
    RecNoticeKind.consentGiven => l.callRecordingConsentGiven(name),
    RecNoticeKind.consentRefused => l.callRecordingConsentRefused(name),
    RecNoticeKind.refusedStopped => l.callRecordingRefusedStopped(name),
    RecNoticeKind.refusedDeleted => l.callRecordingRefusedDeleted(name),
    RecNoticeKind.refusedDeleteFailed => l.callRecordingRefusedDeleteFailed(name),
    RecNoticeKind.notifyFailed => l.callRecordingNotifyFailed,
    RecNoticeKind.failed => l.callRecordingFailed,
    RecNoticeKind.noAudio => l.callRecordingNoAudio,
    RecNoticeKind.tooShort => l.callRecordingTooShort,
    RecNoticeKind.diskFull => l.callRecordingDiskFull,
    RecNoticeKind.limit => l.callRecordingLimit,
    RecNoticeKind.startedBy => l.callRecordingStartedBy(name),
    RecNoticeKind.stoppedBy => l.callRecordingStoppedBy(name),
    RecNoticeKind.newcomer => l.callRecordingNewcomer,
  };
}

/// Qisqa xabar belgisi: boshlandi — "yozish", to'xtadi — "to'xtatish",
/// qolgani (rad, javob yo'q, xato) — "ma'lumot".
IconData callRecordingNoticeIcon(RecNoticeKind kind) => switch (kind) {
  RecNoticeKind.startedBy ||
  RecNoticeKind.newcomer ||
  RecNoticeKind.allowedBy ||
  RecNoticeKind.consentGiven ||
  RecNoticeKind.webClient => AppIcons.recordFill,
  RecNoticeKind.stoppedBy || RecNoticeKind.limit || RecNoticeKind.diskFull => AppIcons.stopFill,
  _ => AppIcons.info,
};
