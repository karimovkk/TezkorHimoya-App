/// Yordam murojaatining Live Activity ko'rinishi (iOS: Dynamic Island va
/// ekran qulfi). Native tomoni: `ios/TezkorLiveActivity/` (tur `support`).
///
/// Ekran qulfini telefonni olgan har kim ko'radi: bu yerga faqat murojaat
/// raqami (`work_id`), operator ismi va holat yoziladi. Xabar matni, mavzu
/// va tavsif HECH QACHON yozilmaydi.
library;

import 'dart:math';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/live_activity/live_content.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';

import '../data/models/support_ticket.dart';

/// Native holat kalitlari (`TezkorActivityAttributes.swift`, tur `support`).
abstract final class SupportLivePhase {
  /// Operator kutilmoqda (yangi yoki qayta ochilgan) — o'sib boruvchi taymer.
  static const waiting = 'waiting';

  /// AI yordamchi javob bermoqda.
  static const ai = 'ai';

  /// Operator ulandi (yoki boshqa operatorga o'tkazildi).
  static const claimed = 'claimed';

  /// Operator javob berdi — o'qilmaganlar soni bilan.
  static const replied = 'replied';

  /// Operator yechim taklif qildi, mijoz tasdig'i kutilmoqda.
  static const confirm = 'confirm';

  /// Yakunlangan (yopilgan, hal qilingan, bekor qilingan).
  static const closed = 'closed';
}

/// Qadamlar: 0 — "Yuborildi", 1 — "Operator ulandi", 2 — "Hal qilindi".
const _stepSent = 0;
const _stepOperator = 1;
const _stepResolved = 2;

/// Operator biriktirilgan holatlar.
bool supportLiveHasOperator(String status) =>
    status == 'claimed' || status == 'transferred' || status == 'waiting_client_confirm';

/// Live Activity'ning o'zgarmas qismi (ochilganda bir marta beriladi).
LiveHeader supportLiveHeader(AppLocalizations l, String ticketId) => LiveHeader(
      kind: LiveKind.support,
      refId: ticketId,
      appName: l.commonAppName,
      headline: l.supportLiveHeadline,
      steps: [l.supportLiveStepSent, l.supportLiveStepOperator, l.supportLiveStepResolved],
      route: Routes.supportTicket(ticketId),
    );

/// Murojaat holati → Live Activity holati. [unread] — ko'rsatiladigan
/// o'qilmaganlar soni (berilmasa murojaatniki; ochiq suhbatda 0).
LiveContent supportLiveContent(AppLocalizations l, SupportTicket t, {int? unread}) {
  final number = t.workId.trim();
  final operator = t.operatorName.trim();
  final count = max(0, unread ?? t.unreadCount);
  // "Nodira Karimova · SUP-0012" (ism noma'lum bo'lsa — faqat raqam).
  final subtitle = [operator, number].where((s) => s.isNotEmpty).join(' · ');

  if (t.isClosed) {
    return LiveContent(
      phase: SupportLivePhase.closed,
      title: l.supportLiveClosed,
      subtitle: subtitle,
      step: _stepResolved,
    );
  }
  switch (t.status) {
    case 'ai_handling':
      return LiveContent(phase: SupportLivePhase.ai, title: l.supportLiveAi, subtitle: number, step: _stepSent);
    case 'waiting_client_confirm':
      return LiveContent(
        phase: SupportLivePhase.confirm,
        title: l.supportLiveConfirm,
        subtitle: subtitle,
        person: operator,
        count: count,
        step: _stepResolved,
      );
    case 'waiting_operator' || 'reopened':
      return _waiting(l, t, number);
  }
  // `claimed`, `transferred` va operatori ma'lum noma'lum holatlar.
  if (!supportLiveHasOperator(t.status) && operator.isEmpty) return _waiting(l, t, number);
  if (count > 0) {
    return LiveContent(
      phase: SupportLivePhase.replied,
      title: l.supportLiveReplied,
      subtitle: subtitle,
      person: operator,
      count: count,
      step: _stepOperator,
    );
  }
  return LiveContent(
    phase: SupportLivePhase.claimed,
    title: t.status == 'transferred' ? l.supportLiveTransferred : l.supportLiveClaimed,
    subtitle: subtitle,
    person: operator,
    step: _stepOperator,
  );
}

/// Operator kutilmoqda: taymer murojaat ochilganidan (qayta ochilgani —
/// oxirgi o'zgarishidan) boshlanadi.
LiveContent _waiting(AppLocalizations l, SupportTicket t, String number) => LiveContent(
      phase: SupportLivePhase.waiting,
      title: l.supportLiveWaiting,
      subtitle: number,
      startedAt: t.status == 'reopened' ? (t.updatedAt ?? t.createdAt) : (t.createdAt ?? t.updatedAt),
      step: _stepSent,
      timerLabel: l.supportLiveWaitingTimer,
    );

/// E'tibor tortish matni (orol kattalashadi, Apple Watch'da ko'rinadi):
/// holatning o'zi, matnsiz.
LiveAlert supportLiveAlert(AppLocalizations l, LiveContent c) =>
    LiveAlert(title: c.title, body: c.subtitle.isNotEmpty ? c.subtitle : l.supportLiveHeadline);
