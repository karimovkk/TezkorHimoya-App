import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/case_step.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/widgets/state_bar.dart';

import 'package:tezkor_himoya_app/features/orders/data/models/market_order.dart';
import 'package:tezkor_himoya_app/features/orders/data/order_text.dart';
import 'package:tezkor_himoya_app/features/orders/logic/order_case.dart';
import 'package:tezkor_himoya_app/features/orders/logic/order_resolution_view.dart';
import 'package:tezkor_himoya_app/features/orders/logic/order_status.dart';

/// Buyurtma holatining yorlig'i (noma'lum holat — o'qiladigan ko'rinish).
String orderStatusLabel(AppLocalizations l, String status) => switch (status.trim().toLowerCase()) {
  'new' => l.ordersStatusNew,
  'waiting_info' => l.ordersStatusWaitingInfo,
  'waiting_docs' => l.ordersStatusWaitingDocs,
  'pending' => l.ordersStatusPending,
  'cancellation_review' => l.ordersStatusCancellationReview,
  'seller_selection' => l.ordersStatusSellerSelection,
  'sent_to_seller' => l.ordersStatusSentToSeller,
  'accepted' => l.ordersStatusAccepted,
  'started' => l.ordersStatusStarted,
  'in_progress' => l.ordersStatusInProgress,
  'result_ready' => l.ordersStatusResultReady,
  'quality_check' => l.ordersStatusQualityCheck,
  'delivered' => l.ordersStatusDelivered,
  'client_confirmation' => l.ordersStatusClientConfirmation,
  'completed' || 'done' => l.ordersStatusCompleted,
  'rated' => l.ordersStatusRated,
  'lost' => l.ordersStatusLost,
  'cancelled' || 'canceled' => l.ordersStatusCancelled,
  'declined' || 'rejected' => l.ordersStatusDeclined,
  'resolution_required' => l.ordersStatusResolutionRequired,
  'reassigned' => l.ordersStatusReassigned,
  // Operator yopgan buyurtma.
  final s when resolutionClosingStatuses.contains(s) => l.ordersPhaseClosed,
  // Mijoz tomonidagi rasmiylashtirish va qabul bosqichi so'zlari ko'rsatilmaydi — neytral nom.
  final s when caseStageOf(s) == CaseStage.accept || s == 'paid' => l.ordersStatusAccepted,
  final s => s.isEmpty ? '' : humanize(s),
};

/// Ijrochi rad etgan yoki javob bermagan: call-markaz qarori kutilmoqda.
bool orderNeedsResolution(MarketOrder o) => o.status == 'resolution_required';

/// Ko'rsatiladigan mutaxassis ismi. Operator yangi mutaxassis qidirayotganda
/// buyurtmada avvalgi ijrochi nomi qolishi mumkin — u ko'rsatilmaydi ('').
String orderSellerName(MarketOrder o) => OrderCase.sellerNameOf(o);

/// Tafsilotdagi faza nomi (qaror kutilsa — shu).
String orderPhaseLabel(AppLocalizations l, MarketOrder o, MarketPhase phase) {
  if (orderNeedsResolution(o)) return l.ordersStatusResolutionRequired;
  if (phase == MarketPhase.cancelled && resolutionClosingStatuses.contains(o.status)) return l.ordersPhaseClosed;
  return switch (phase) {
    MarketPhase.pending => l.ordersPhaseAccepting,
    MarketPhase.ready => l.ordersStatusAccepted,
    MarketPhase.inProgress => l.ordersPhaseInProgress,
    MarketPhase.review => l.ordersPhaseReview,
    MarketPhase.completed => l.ordersPhaseCompleted,
    MarketPhase.rated => l.ordersPhaseRated,
    MarketPhase.cancelled => l.ordersPhaseCancelled,
  };
}

/// Mutaxassis boshqasiga almashtirilmoqda (avvalgisi rad etgan yoki operator
/// topshirgan) — faqat shu holatda "boshqa mutaxassisga topshirildi" matnlari.
/// Asos — almashtirish tarixidagi haqiqiy yozuv ([MarketOrder.reassigned]);
/// `waiting_replacement_acceptance` ning o'zi emas: mijoz o'zi tanlagan
/// mutaxassisni kutayotgan buyurtmada ham kelishi mumkin (GM A1, 2026-11-23).
bool orderReplacing(MarketOrder o) => o.reassigned;

/// Qisqa qiymatlar ajratgichi: "Bekor qilindi · 18.11.2026". Nuqtadan
/// keyin bo'linmas bo'sh joy — qator bo'linsa, nuqta qator oxirida osilib
/// qolmaydi, keyingi qiymat bilan birga o'tadi.
const orderSep = ' \u00B7\u00A0';

/// Ishning so'nggi holatlari: backend nomi bilan ko'rsatiladi ("Natija tayyor",
/// "Sifat tekshiruvida", "Topshirildi", "Tasdiqlashingiz kutilmoqda") —
/// "Mutaxassis ishlamoqda" emas.
const _lateWork = {'result_ready', 'quality_check', 'delivered', 'client_confirmation'};

/// Ish so'nggi holatda (natija tayyor va undan keyin, hali yakunlanmagan).
bool orderLateWork(MarketOrder o) => _lateWork.contains(o.status);

/// 4 qadam nomlari (bosh sahifa kartasidagidek): so'rov, qabul, jarayonda, natija.
List<String> orderStepLabels(AppLocalizations l) => [
  l.ordersStepRequest,
  l.ordersStepAccept,
  l.ordersStepWork,
  l.ordersStepDone,
];

/// Ish holati qatori ([StateBar]): belgi, nomi, qisqa izohi va ohangi.
/// Holat rang bilan emas, belgi bilan farqlanadi; qizil — faqat muddati
/// o'tgan ish; kulrang — yopilgan. Ish kartasidagi qum soat (mutaxassis
/// tayinlanmoqda) bilan takrorlanmasin — so'rov holatida belgi boshqa.
typedef OrderStateLine = ({IconData icon, String title, String text, StateBarTone tone});

/// Shu holat qatori ([now] — topshirish muddati o'tganmi).
OrderStateLine orderStateLine(AppLocalizations l, OrderCase c, DateTime now) {
  final o = c.order;
  OrderStateLine line(IconData icon, String title, [String text = '', StateBarTone tone = StateBarTone.info]) =>
      (icon: icon, title: title, text: text, tone: tone);
  switch (c.kind) {
    case OrderCaseKind.request:
      return line(AppIcons.findLawyer, l.ordersStageTextMatching, l.ordersRequestShort);
    case OrderCaseKind.awaiting:
      final left = c.leftAt(now);
      final over = left != null && left == Duration.zero;
      if (orderReplacing(o)) {
        return line(AppIcons.group, l.ordersReplacementTitle, over ? '' : l.ordersAwaitingShort);
      }
      return line(AppIcons.hourglass, l.ordersPhaseAccepting, over ? l.ordersAwaitingOver : l.ordersAwaitingShort);
    case OrderCaseKind.choose:
      return line(AppIcons.scales, l.ordersChooseTitle, l.ordersChooseShort);
    case OrderCaseKind.resolving:
      return line(AppIcons.support, l.ordersStatusResolutionRequired, l.ordersResolvingShort);
    case OrderCaseKind.starting:
      return line(AppIcons.hourglass, l.ordersStartWaitClient, l.ordersStartWaitShort);
    case OrderCaseKind.working:
      final due = o.expectedCompletedAt;
      final dueText = due == null ? '' : l.ordersDueOn(formatDateTime(due));
      if (o.paused) return line(AppIcons.pauseCircle, l.ordersPaused, l.ordersPausedShort);
      if (o.deadlinePaused) return line(AppIcons.pauseCircle, l.ordersDeadlinePaused, l.ordersDeadlinePausedText);
      if (orderLateWork(o)) {
        final title = orderStatusLabel(l, o.status);
        return switch (o.status) {
          'quality_check' => line(AppIcons.shieldCheck, title, dueText),
          'client_confirmation' => line(AppIcons.hourglass, title),
          'delivered' => line(AppIcons.documentDone, title),
          _ => line(AppIcons.documentDone, title, dueText),
        };
      }
      if (due != null && !due.isAfter(now)) {
        return line(AppIcons.overdue, l.ordersOverdue, dueText, StateBarTone.danger);
      }
      if (o.complaint.reworkRequired) return line(AppIcons.sync, l.ordersRework, dueText);
      return line(AppIcons.schedule, l.ordersStageTextWork, dueText);
    case OrderCaseKind.review:
      return line(AppIcons.pauseCircle, l.ordersPhaseReview, l.ordersDeadlinePaused);
    case OrderCaseKind.done:
      return c.rateOpenAt(now)
          ? line(AppIcons.star, l.ordersRatingTitle)
          : line(AppIcons.success, l.ordersPhaseCompleted, formatDate(o.completedAt));
    case OrderCaseKind.rated:
      return line(AppIcons.starFill, l.ordersPhaseRated, formatDate(o.completedAt));
    case OrderCaseKind.cancelled:
      if (resolutionClosingStatuses.contains(o.status)) {
        return line(AppIcons.lock, l.ordersPhaseClosed, l.ordersLeadClosed, StateBarTone.neutral);
      }
      return line(AppIcons.cancel, l.ordersCancelledTitle, l.ordersCancelledText, StateBarTone.neutral);
  }
}

/// Holat qatori vaqti: mutaxassis javobi va tanlov — sanoq (`24:12`),
/// ishda — topshirishgacha ("2 kun", "5 soat"); boshqasida — ''.
String orderStateTime(AppLocalizations l, OrderCase c, DateTime now) {
  switch (c.kind) {
    case OrderCaseKind.awaiting || OrderCaseKind.choose:
      final left = c.leftAt(now);
      return left == null || left == Duration.zero ? '' : orderClock(left);
    case OrderCaseKind.working:
      final o = c.order;
      final due = o.expectedCompletedAt;
      if (due == null || o.paused || o.deadlinePaused || !due.isAfter(now)) return '';
      // Natija topshirilgan — topshirishgacha qolgan vaqt endi kerak emas.
      if (o.status == 'delivered' || o.status == 'client_confirmation') return '';
      return orderDueLeft(l, due.difference(now));
    default:
      return '';
  }
}

/// Sanoq: `mm:ss`, bir soatdan ko'p bo'lsa — `h:mm:ss`.
String orderClock(Duration left) {
  final total = left.isNegative ? 0 : left.inSeconds;
  final h = total ~/ 3600;
  final m = (total % 3600) ~/ 60;
  final s = total % 60;
  final mm = m.toString().padLeft(2, '0');
  final ss = s.toString().padLeft(2, '0');
  return h > 0 ? '$h:$mm:$ss' : '$mm:$ss';
}

/// Topshirishgacha qolgan vaqt (qisqa): "2 kun", "5 soat", "40 daqiqa".
String orderDueLeft(AppLocalizations l, Duration left) {
  if (left.inDays >= 1) return l.ordersDueDays(left.inDays);
  if (left.inHours >= 1) return l.ordersDueHours(left.inHours);
  return l.ordersDueMinutes(left.inMinutes < 1 ? 1 : left.inMinutes);
}

/// Bog'lanish kanali nomi.
String orderChannelLabel(AppLocalizations l, String channel) => switch (channel) {
  'chat' => l.ordersChannelChat,
  'audio' => l.ordersChannelAudio,
  'video' => l.ordersChannelVideo,
  'meeting' => l.ordersChannelMeeting,
  _ => humanize(channel),
};

/// Bog'lanish tezligi (buyurtma formasidagi kod): `within_15_min`,
/// `within_1_hour`, `today`, `tomorrow`. Noma'lum kod — '' (unda backend
/// yozuvi ko'rsatiladi).
String orderSpeedLabel(AppLocalizations l, String code) => switch (code) {
  'within_15_min' => l.ordersSpeedWithin15Min,
  'within_1_hour' => l.ordersSpeedWithin1Hour,
  'today' => l.ordersSpeedToday,
  'tomorrow' => l.ordersSpeedTomorrow,
  _ => '',
};

/// Bekor qilish so'rovi qarori.
String orderOutcomeText(AppLocalizations l, String action) => switch (action) {
  'continue' => l.ordersOutcomeContinue,
  'new_terms' => l.ordersOutcomeNewTerms,
  'cancel' => l.ordersOutcomeCancel,
  'reassign' => l.ordersOutcomeReassign,
  _ => l.ordersOutcomeOther,
};

/// Qolgan vaqt matni: soat bo'lsa "N soat M daqiqa", aks holda [withSeconds]
/// bo'lsa `mm:ss`, bo'lmasa "M daqiqa".
String orderTimeLeft(AppLocalizations l, Duration left, {bool withSeconds = false}) {
  if (left <= Duration.zero) return l.ordersTimeUp;
  final total = left.inSeconds;
  final h = total ~/ 3600;
  final m = (total % 3600) ~/ 60;
  final s = total % 60;
  if (withSeconds && h == 0) return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  return h > 0 ? l.ordersHoursLeft(h, m) : l.ordersMinutesLeft(m < 1 ? 1 : m);
}
