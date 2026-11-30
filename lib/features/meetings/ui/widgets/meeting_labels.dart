import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/calls/invite_search.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/widgets/state_bar.dart';

import 'package:tezkor_himoya_app/features/meetings/data/models/meeting_item.dart';
import 'package:tezkor_himoya_app/features/meetings/logic/meeting_rules.dart';

/// Uchrashuv kartalari va tarix uchun matn va belgilar (tarjimalar shu yerda).
abstract final class MeetingLabels {
  /// Nomsiz qo'ng'iroqda nom o'rnida boshqa tomonning ismi (u tashkilotchi bo'lsa).
  static bool titleIsCaller(MeetingItem m, String me) =>
      m.title.isEmpty && !MeetingRules.mine(m, me) && m.callerName.isNotEmpty;

  /// Nom: uchrashuv nomi, bo'lmasa (boshqa tomon boshlagan) — uning ismi,
  /// bo'lmasa «Nomsiz uchrashuv».
  static String title(AppLocalizations l, MeetingItem m, String me) =>
      m.title.isNotEmpty ? m.title : (titleIsCaller(m, me) ? m.callerName : l.meetingsUntitled);

  /// «Siz tashkilotchisiz» yoki «Tashkilotchi: X».
  static String host(AppLocalizations l, MeetingItem m, String me) => MeetingRules.mine(m, me)
      ? l.meetingsHostedByYou
      : l.meetingsHostedBy(m.callerName.isNotEmpty ? m.callerName : l.callsSomeone);

  /// Son va birlik orasida bo'linmas bo'shliq ("4 / ishtirokchi" bo'lib qolmasin).
  static String _glue(String s) => s.replaceFirst(' ', '\u00A0');

  /// «4 ishtirokchi» (son va so'z bir qatorda).
  static String people(AppLocalizations l, int n) => _glue(l.meetingsParticipants(n));

  /// Davomiylik (web `fmtDuration`): «45 soniya», «24 daq», «1 soat 5 daq»
  /// ('' — noma'lum).
  static String duration(AppLocalizations l, int seconds) {
    if (seconds <= 0) return '';
    if (seconds < 60) return _glue(l.meetingsDurSec(seconds));
    final mins = (seconds / 60).round();
    if (mins < 60) return _glue(l.meetingsDurMin(mins));
    final h = mins ~/ 60;
    final m = mins % 60;
    return m > 0 ? '${_glue(l.meetingsDurHour(h))} ${_glue(l.meetingsDurMin(m))}' : _glue(l.meetingsDurHour(h));
  }

  static bool _sameDay(DateTime a, DateTime b) {
    final x = a.toLocal();
    final y = b.toLocal();
    return x.year == y.year && x.month == y.month && x.day == y.day;
  }

  /// Bugun bo'lsa — soat, aks holda sana va soat.
  static String when(DateTime at, DateTime now) => _sameDay(at, now) ? formatTime(at) : formatDateTime(at);

  /// «40 daqiqadan keyin» / «3 soatdan keyin» / «2 kundan keyin» ('' — o'tgan).
  static String startsIn(AppLocalizations l, DateTime at, DateTime now) {
    final mins = (at.difference(now).inSeconds / 60).ceil();
    if (mins <= 0) return '';
    if (mins < 60) return l.meetingsStartsInMin(mins);
    final hours = mins ~/ 60;
    if (hours < 48) return l.meetingsStartsInHour(hours);
    return l.meetingsStartsInDay(hours ~/ 24);
  }

  /// Karta belgisi: audio — telefon, rejalashtirilgan — kalendar, qolgani — video.
  static IconData glyph(MeetingItem m) {
    if (m.isAudio) return AppIcons.callFill;
    if (m.callStatus == 'scheduled') return AppIcons.calendar;
    return AppIcons.videoFill;
  }

  /// Faol va rejalashtirilgan karta holat qatori.
  static ({IconData icon, String title, String text, StateBarTone tone}) stateBar(
    AppLocalizations l,
    MeetingItem m,
    DateTime now,
  ) {
    final at = m.startedAt;
    switch (MeetingRules.stateOf(m, now)) {
      case MeetingState.live:
        return (
          icon: m.isAudio ? AppIcons.callFill : AppIcons.videoFill,
          title: l.meetingsStateLive,
          text: at == null ? '' : l.meetingsSince(when(at, now)),
          tone: StateBarTone.info,
        );
      case MeetingState.opensLater:
        final today = at != null && _sameDay(at, now);
        return (
          icon: AppIcons.calendar,
          title: at == null
              ? l.meetingsFilterScheduled
              : (today ? l.meetingsOpensAt(formatTime(at)) : l.meetingsOpensOn(formatDateTime(at))),
          text: at == null ? '' : startsIn(l, at, now),
          tone: StateBarTone.info,
        );
      case MeetingState.closedNow:
        return (icon: AppIcons.lockClock, title: l.meetingsJoinClosed, text: '', tone: StateBarTone.neutral);
      case MeetingState.ready:
        return (
          icon: AppIcons.calendarCheck,
          title: l.meetingsReady,
          text: at == null ? '' : when(at, now),
          tone: StateBarTone.info,
        );
      case MeetingState.ended:
      case MeetingState.cancelled:
      case MeetingState.expired:
      case MeetingState.missed:
        return (icon: AppIcons.history, title: pastState(l, m, now), text: '', tone: StateBarTone.neutral);
    }
  }

  /// O'tgan uchrashuv holati: «Tugagan · 12:34», «Bekor qilingan»,
  /// «Muddati o'tgan», «Javobsiz».
  static String pastState(AppLocalizations l, MeetingItem m, DateTime now) {
    switch (MeetingRules.stateOf(m, now)) {
      case MeetingState.cancelled:
        return l.meetingsCancelled;
      case MeetingState.expired:
        return l.meetingsExpired;
      case MeetingState.missed:
        return l.meetingsMissed;
      default:
        final d = duration(l, m.seconds);
        return d.isEmpty ? l.meetingsEnded : l.meetingsEndedFor(d);
    }
  }

  /// Qidiruvdagi odam guruhi.
  static String role(AppLocalizations l, InviteRole r) => switch (r) {
    InviteRole.client => l.meetingsRoleClient,
    InviteRole.advokat => l.meetingsRoleAdvokat,
    InviteRole.yurist => l.meetingsRoleYurist,
    InviteRole.operator => l.meetingsRoleOperator,
    InviteRole.other => '',
  };

  /// Tarixdagi tur nomi.
  static String logKind(AppLocalizations l, CallLogKind k) => switch (k) {
    CallLogKind.outgoing => l.meetingsLogOutgoing,
    CallLogKind.answered => l.meetingsLogAnswered,
    CallLogKind.declined => l.meetingsLogDeclined,
    CallLogKind.missed => l.meetingsLogMissed,
    CallLogKind.live => l.meetingsLogRinging,
  };

  static IconData logIcon(CallLogKind k) => switch (k) {
    CallLogKind.outgoing => AppIcons.phoneOutgoing,
    CallLogKind.answered => AppIcons.phoneIncoming,
    CallLogKind.declined => AppIcons.callOff,
    CallLogKind.missed => AppIcons.callMissed,
    CallLogKind.live => AppIcons.callFill,
  };
}
