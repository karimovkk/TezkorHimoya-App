import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/live_activity/live_content.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/utils/contact_guard.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';

import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_request.dart';
import 'package:tezkor_himoya_app/features/urgent/logic/urgent_names.dart';

/// Tezkor advokat Live Activity holatlari (`kind: urgent`). Native dizayn
/// rang va belgini shunga qarab tanlaydi
/// (`ios/TezkorLiveActivity/TezkorActivityAttributes.swift`).
abstract final class UrgentLivePhase {
  /// Navbatda, advokat qidirilmoqda.
  static const searching = 'searching';

  /// Express/YTH: navbatchi advokat bo'shashi kutilmoqda.
  static const queued = 'queued';
  static const assigned = 'assigned';
  static const scheduled = 'scheduled';
  static const live = 'live';
  static const done = 'done';

  /// Bekor qilingan yoki muddati o'tgan.
  static const cancelled = 'cancelled';

  /// Yakuniy holat — Live Activity yopiladi.
  static bool isFinal(String phase) => phase == done || phase == cancelled;

  /// Oldinga siljish tartibi (bekor qilish bu qatorda emas).
  static const _rank = {searching: 0, queued: 0, assigned: 1, scheduled: 2, live: 3, done: 4};
}

/// Live Activity'ning o'zgarmas qismi (ochilganda bir marta beriladi; til
/// yoki tugma o'zgarsa orol qayta yaratiladi). Uchrashuv vaqti kelganda
/// (`staleAt`) ilova yangilamasa ham "Uchrashuv vaqti keldi" chiqadi.
/// [enter] — "Kirish" tugmasi (so'rov sahifasi: u yerda "Uchrashuvga kirish"),
/// faqat belgilangan uchrashuvda ([urgentLiveEnters]).
LiveHeader urgentLiveHeader(AppLocalizations l, String requestId, {bool enter = false}) => LiveHeader(
  kind: LiveKind.urgent,
  refId: requestId,
  appName: l.commonAppName,
  headline: l.urgentLiveHeadline,
  steps: [l.urgentStepSent, l.urgentStepAccepted, l.urgentStepConsult, l.urgentStepDone],
  route: Routes.urgentRequest(requestId),
  staleText: l.urgentLiveTimeCame,
  actions: [if (enter) LiveAction(label: l.urgentLiveEnter, route: Routes.urgentRequest(requestId))],
);

/// "Kirish" tugmasi kerakmi: belgilangan uchrashuv (vaqti kelganda ham).
bool urgentLiveEnters(String phase) => phase == UrgentLivePhase.scheduled;

/// "Uchrashuv vaqti keldi" payti (`staleAt`): faqat belgilangan uchrashuvda.
DateTime? urgentLiveStaleAt(UrgentRequest r, LiveContent c) =>
    c.phase == UrgentLivePhase.scheduled ? r.scheduledAt : null;

/// Baholash oynasi qachongacha ochiq ([now] dan keyin bo'lsa): mijoz hali
/// baholamagan va backend `rating.deadline_at` bergan. Aks holda — null.
DateTime? urgentLiveRateUntil(UrgentRequest r, DateTime now) {
  final until = r.rating.deadlineAt;
  if (!r.rating.isOpen || until == null || !until.isAfter(now)) return null;
  return until;
}

/// iOS 26+: rejalashtirilgan orol uchrashuvdan [minutes] daqiqa oldin
/// ochilganda (orol kattalashadi, ovoz).
LiveAlert urgentLiveSoonAlert(AppLocalizations l, UrgentRequest r, {required int minutes}) {
  final name = _safeName(r.assignedLawyerName);
  return LiveAlert(
    title: l.urgentLiveSoon(minutes),
    body: name.isNotEmpty ? name : UrgentNames.kind(l, r.serviceKind, r.serviceTitle),
  );
}

/// So'rov → Live Activity holati.
///
/// Ekran qulfida hamma ko'radi: mijoz yozgan matn (`need`), telefon va
/// boshqa kontaktlar qo'yilmaydi — faqat holat, xizmat nomi, advokat ismi
/// va vaqt. [onDuty] — yaratish javobidan ma'lum bo'lgan express/YTH
/// belgisi (yozuvda `assignment_mode`/`immediate_call` bo'lmasa ham).
LiveContent urgentLiveContent(AppLocalizations l, UrgentRequest r, {DateTime? now, bool onDuty = false}) {
  final at = now ?? DateTime.now();
  final service = UrgentNames.kind(l, r.serviceKind, r.serviceTitle);
  final name = _safeName(r.assignedLawyerName);
  // `UrgentNames.step` 1–4 (0 — bekor qilingan) → 0 dan, -1 — qadamlarsiz.
  final step = UrgentNames.step(r.status) - 1;
  switch (r.status) {
    case 'claimed':
      return LiveContent(
        phase: UrgentLivePhase.assigned,
        title: l.urgentLiveAssigned,
        subtitle: name.isNotEmpty ? l.urgentLiveContactSoon(name) : service,
        person: name,
        step: step,
      );
    case 'scheduled':
      final when = r.scheduledAt;
      final ahead = when != null && when.isAfter(at);
      return LiveContent(
        phase: UrgentLivePhase.scheduled,
        title: when == null ? l.urgentLiveScheduled : l.urgentLiveScheduledAt(_when(when, at)),
        subtitle: service,
        person: name,
        // O'tib ketgan vaqt — taymersiz (holat hali yangilanmagan).
        endsAt: ahead ? when : null,
        timerLabel: ahead ? l.urgentLiveLeft : '',
        step: step,
      );
    case 'in_progress':
    case 'meeting_active':
      return LiveContent(
        phase: UrgentLivePhase.live,
        title: l.urgentLiveInProgress,
        subtitle: service,
        person: name,
        startedAt: _since(r),
        step: step,
      );
    case 'completed':
      // Baholash oynasi ochiq: qachongacha (orol shu paytda yopiladi).
      final rateUntil = urgentLiveRateUntil(r, at);
      return LiveContent(
        phase: UrgentLivePhase.done,
        title: l.urgentLiveDone,
        subtitle: rateUntil != null
            ? l.urgentLiveRateBy(_when(rateUntil, at))
            : (r.rating.submitted ? service : l.urgentLiveRateHint),
        endsAt: rateUntil,
        timerLabel: rateUntil != null ? l.urgentLiveLeft : '',
        step: step,
      );
    case 'cancelled':
    case 'expired':
      return LiveContent(
        phase: UrgentLivePhase.cancelled,
        title: r.status == 'expired' ? l.urgentLiveExpired : l.urgentLiveCancelled,
        subtitle: service,
        step: step,
      );
  }
  // Noma'lum yakuniy holat (lifecycle bo'yicha) — bekor qilingan kabi yopiladi.
  if (r.isFinal) {
    return LiveContent(phase: UrgentLivePhase.cancelled, title: l.urgentLiveCancelled, subtitle: service);
  }
  // `open_pool` (va noma'lum faol holat): advokat kutilmoqda. Express qo'ng'iroq
  // ulanmay navbatga qaytgan bo'lsa (2026-11-23) — sarlavha shuni aytadi, vaqt
  // qaytgandan beri.
  final duty = onDuty || r.assignmentMode == UrgentRequest.directOnDutyCall || r.immediateCall;
  final back = r.expressUnanswered ? r.poolReturn : null;
  final since = back?.at ?? r.createdAt;
  return LiveContent(
    phase: duty ? UrgentLivePhase.queued : UrgentLivePhase.searching,
    title: back != null
        ? (r.poolReturnByClient ? l.urgentHeadCallCancelled : l.urgentHeadUnanswered)
        : (duty ? l.urgentLiveQueued : l.urgentLiveSearching),
    subtitle: service,
    startedAt: since,
    timerLabel: since != null ? l.urgentLiveWaiting : '',
    step: step,
  );
}

/// Yangilanishda e'tibor tortish: faqat holat OLDINGA siljiganda (advokat
/// biriktirildi, uchrashuv belgilandi, maslahat boshlandi, yakunlandi).
/// Birinchi ko'rsatishda ([previousPhase] null), takrorda, orqaga
/// qaytishda va bekor qilinganda — yo'q.
LiveAlert? urgentLiveAlert(String? previousPhase, LiveContent next) {
  final from = UrgentLivePhase._rank[previousPhase];
  final to = UrgentLivePhase._rank[next.phase];
  if (from == null || to == null || to <= from) return null;
  return LiveAlert(title: next.title, body: next.subtitle);
}

/// Ism ekran qulfiga faqat kontaktsiz bo'lsa chiqadi (ism o'rnida telefon
/// kelib qolsa ham ko'rinmasin).
String _safeName(String raw) {
  final name = raw.trim();
  return name.isEmpty || hasContactDetails(name) ? '' : name;
}

/// Bugun bo'lsa faqat vaqt (`14:05`), bo'lmasa sana bilan.
String _when(DateTime when, DateTime now) {
  final a = when.toLocal();
  final b = now.toLocal();
  final today = a.year == b.year && a.month == b.month && a.day == b.day;
  return today ? formatTime(when) : formatDateTime(when);
}

/// Joriy holat boshlangan vaqt (holat tarixidagi oxirgi o'tish).
DateTime? _since(UrgentRequest r) {
  for (final c in r.statusHistory.reversed) {
    if (c.to == r.status && c.at != null) return c.at;
  }
  return null;
}
