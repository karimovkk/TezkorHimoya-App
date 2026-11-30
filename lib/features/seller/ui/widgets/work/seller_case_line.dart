import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/widgets/state_bar.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/models/seller_order.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/answer_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/order_timing.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/seller_order_case.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/work_labels.dart';

/// Ish kartasidagi holat qatori ([StateBar]) — belgi, nomi, izohi, vaqti va
/// ohangi. Holat sahifada bir marta ko'rsatiladi (shu qatorda).
typedef SellerCaseLine = ({IconData icon, String title, String text, String time, StateBarTone tone});

/// Sanoq: `mm:ss`, bir soatdan ko'p bo'lsa — `h:mm:ss` (raqamlar sakramaydi —
/// [StateBar] vaqti `tabularFigures` bilan).
String sellerClock(Duration left) {
  final total = left.isNegative ? 0 : left.inSeconds;
  final h = total ~/ 3600;
  final mm = ((total % 3600) ~/ 60).toString().padLeft(2, '0');
  final ss = (total % 60).toString().padLeft(2, '0');
  return h > 0 ? '$h:$mm:$ss' : '$mm:$ss';
}

/// Topshirishgacha qolgan vaqt: "2 kun", "5 soat"; bir soatdan kam — jonli
/// `mm:ss` (5 daqiqadan kam qolganda qizil — `CaseCountdown.lawyerWarn`).
/// Kunlar yuqoriga yaxlitlanadi (1 kun 3 soat — "2 kun"; web `leftCalendar`).
String sellerDueLeft(AppLocalizations l, Duration left) {
  if (left.inDays >= 1) return l.sellerWorkDurationDay((left.inMilliseconds / Duration.millisecondsPerDay).ceil());
  if (left.inHours >= 1) return l.sellerWorkDurationHour(left.inHours);
  return sellerClock(left);
}

/// Davomiylik so'z bilan: "2 kun 3 soat", "3 soat 20 daqiqa", "20 daqiqa"
/// (kamida 1 daqiqa) — to'xtatilgan muddatning qolgani uchun.
String sellerSpan(AppLocalizations l, Duration d) {
  final total = d.inMinutes < 1 ? 1 : d.inMinutes;
  final days = total ~/ 1440;
  final hours = (total % 1440) ~/ 60;
  final minutes = total % 60;
  if (days > 0) {
    return [l.sellerWorkDurationDay(days), if (hours > 0) l.sellerWorkDurationHour(hours)].join(' ');
  }
  if (hours > 0) {
    return [l.sellerWorkDurationHour(hours), if (minutes > 0) l.sellerWorkDurationMinute(minutes)].join(' ');
  }
  return l.sellerWorkDurationMinute(minutes);
}

/// Qayta ochilgan ish sarlavhasi: "Ish qayta ochildi · 2-marta" (necha
/// marta — aytilmagan bo'lsa, sonsiz).
String sellerReworkTitle(AppLocalizations l, SellerOrder o) =>
    o.rework.iteration > 0 ? l.sellerOrdersReworkTitleN(o.rework.iteration) : l.sellerOrdersReworkTitle;

/// [c] ning holat qatori. [left] — sanoqdan qolgan vaqt (null — sanoqsiz;
/// `Duration.zero` — muddat o'tdi); [warn] — 5 daqiqadan kam qoldi yoki
/// muddat o'tdi (qizil). Javob kutayotgan buyurtmada [outcome] — berilgan
/// javob natijasi, [canAnswer] = false — `accept_orders` yopiq (faqat
/// o'qish); 403 sababi ([AnswerOutcome.forbidden]) chaqiruvchida (matni
/// server javobidan). [viewerId] — ko'ruvchi (hozircha ishlatilmaydi).
///
/// Sanoq qaysi muddatga — `OrderTiming.caseDeadline`: javob, topshirish
/// (ish kunlari — "3 ish kuni", shanba-yakshanba izohi bilan; kechikish —
/// kun yoki soatda; to'xtatilgan — qolgan vaqt), qayta bajarish (shikoyatdan
/// keyin) yoki mijozning baholash oynasi. Boshqa mutaxassisdan o'tkazilgan
/// biriktirishda — avvalgi chat ko'rinmasligi aytiladi.
SellerCaseLine sellerCaseLine(
  AppLocalizations l,
  SellerOrderCase c, {
  Duration? left,
  bool warn = false,
  AnswerOutcome? outcome,
  bool canAnswer = true,
  String viewerId = '',
  DateTime? now,
}) {
  final o = c.order;
  final at = now ?? DateTime.now().toUtc();
  final time = left == null ? '' : sellerClock(left);
  final over = left != null && left == Duration.zero;
  SellerCaseLine line(IconData icon, String title, {String text = '', String time = '', StateBarTone? tone}) =>
      (icon: icon, title: title, text: text, time: time, tone: tone ?? StateBarTone.info);
  switch (c.kind) {
    case SellerOrderKind.awaiting:
      switch (outcome) {
        case AnswerOutcome.accepted:
          return line(AppIcons.success, l.sellerWorkAccepted, text: l.sellerWorkAcceptedText);
        case AnswerOutcome.declined:
          return line(AppIcons.cancel, l.sellerWorkDeclined, tone: StateBarTone.neutral);
        case AnswerOutcome.taken:
          return line(AppIcons.group, l.sellerWorkOrderTaken, tone: StateBarTone.neutral);
        case AnswerOutcome.expired:
          return line(
            AppIcons.timer,
            l.sellerWorkRespondOver,
            text: l.sellerWorkOrderExpired,
            tone: StateBarTone.danger,
          );
        case AnswerOutcome.forbidden:
          return line(AppIcons.lock, l.sellerWorkOrderForbidden, tone: StateBarTone.neutral);
        case null:
          break;
      }
      if (over) {
        return line(
          AppIcons.timer,
          l.sellerWorkRespondOver,
          text: l.sellerKitAnswerOverText,
          tone: StateBarTone.danger,
        );
      }
      if (!canAnswer) {
        return line(
          AppIcons.pauseCircle,
          l.sellerKitReadOnlyTitle,
          text: l.sellerKitReadOnlyText,
          time: time,
          tone: StateBarTone.neutral,
        );
      }
      return line(
        AppIcons.timer,
        l.sellerKitAnswerNow,
        // Boshqa mutaxassisdan o'tkazilgan: avvalgi chat ko'rinmaydi, yangisi ochiladi.
        text: o.reassigned ? l.sellerOrdersReassignedHint : l.sellerOrdersAnswerAssignHint,
        time: time,
        tone: warn ? StateBarTone.danger : StateBarTone.info,
      );
    case SellerOrderKind.preparing:
      return line(AppIcons.hourglass, l.sellerOrdersPreparingTitle, text: l.sellerOrdersPreparingText);
    case SellerOrderKind.start:
      // Ishga tayyor, lekin server hozir boshlashga ruxsat bermagan — faqat holat.
      if (!c.view.showStart) return line(AppIcons.hourglass, l.sellerWorkPhaseReady);
      final duration = WorkLabels.duration(l, o.duration);
      return line(
        AppIcons.rocket,
        l.sellerOrdersStartTitle,
        text: duration.isEmpty ? l.sellerOrdersStartText : l.sellerWorkStartDuration(duration),
      );
    case SellerOrderKind.working:
      // Shikoyatdan keyin qayta ochilgan ish — o'z muddati bilan.
      final rework = o.rework.required;
      final due = rework ? (o.rework.deadlineAt ?? o.expectedCompletedAt) : o.expectedCompletedAt;
      final title = rework ? sellerReworkTitle(l, o) : l.sellerWorkPhaseInProgress;
      final icon = rework ? AppIcons.refresh : AppIcons.timer;
      if (o.deadlinePaused) {
        final rest = pausedLeftOf(o);
        return line(
          AppIcons.pauseCircle,
          rework ? title : l.sellerWorkDeadlinePaused,
          text: rest == null
              ? (rework ? l.sellerWorkDeadlinePaused : '')
              : l.sellerOrdersPausedLeft(sellerSpan(l, rest)),
          tone: StateBarTone.neutral,
        );
      }
      if (due == null) {
        return line(rework ? icon : AppIcons.checklist, title, text: rework ? '' : l.sellerWorkLeadInProgress);
      }
      final dueText = rework ? l.sellerOrdersReworkDue(formatDateTime(due)) : l.sellerWorkDueOn(formatDateTime(due));
      if (over || (left == null && !due.isAfter(at))) {
        final late = overdueOf(at, due);
        return line(
          AppIcons.timer,
          rework ? l.sellerOrdersReworkOver : l.sellerOrdersOverdueTitle,
          text: [
            late.days > 0 ? l.sellerOrdersOverdueDays(late.days) : l.sellerOrdersOverdueHours(late.hours),
            dueText,
          ].join(' · '),
          tone: StateBarTone.danger,
        );
      }
      // Ish kunlari (dushanba–juma): bir kundan ko'p qolganda — ish kunlari soni.
      final business = !rework && (o.duration?.business ?? false) && left != null && left.inDays >= 1;
      return line(
        icon,
        title,
        text: business ? '$dueText\n${l.sellerOrdersWeekendNote}' : dueText,
        time: left == null
            ? ''
            : (business ? l.sellerOrdersBusinessDays(OrderTiming.businessDaysLeft(at, due)) : sellerDueLeft(l, left)),
        tone: warn ? StateBarTone.danger : StateBarTone.info,
      );
    case SellerOrderKind.paused:
      return line(
        AppIcons.pauseCircle,
        l.sellerOrdersPausedTitle,
        text: l.sellerOrdersPausedText,
        tone: StateBarTone.neutral,
      );
    case SellerOrderKind.review:
      // Muddat to'xtatilgan: qolgan vaqt (backend aytgan bo'lsa).
      final rest = pausedLeftOf(o);
      return line(
        AppIcons.hourglass,
        l.sellerWorkCancelReviewTitle,
        text: rest == null ? l.sellerWorkCancelReviewSeller : l.sellerOrdersPausedLeft(sellerSpan(l, rest)),
        tone: StateBarTone.neutral,
      );
    case SellerOrderKind.resolving:
      return line(AppIcons.support, l.sellerWorkOrderResolutionRequired, text: l.sellerWorkResolutionNote);
    case SellerOrderKind.delivered:
      // Mijozning baholash oynasi ochiq: qolgan vaqt.
      if (left != null && OrderTiming.ratingOpen(c) && !over) {
        return line(
          AppIcons.hourglass,
          l.sellerOrdersDeliveredTitle,
          text: l.sellerOrdersRatingWindowText,
          time: time,
          // Mijozning oynasi — advokat muddati emas: qizil emas.
          tone: StateBarTone.info,
        );
      }
      return line(AppIcons.success, l.sellerOrdersDeliveredTitle, text: l.sellerWorkOrderClientConfirmation);
    case SellerOrderKind.rated:
      final r = o.ratingValue;
      return line(
        AppIcons.starFill,
        l.sellerWorkClientRating,
        time: r.toStringAsFixed(r % 1 == 0 ? 0 : 1),
        tone: StateBarTone.info,
      );
    case SellerOrderKind.cancelled:
      return line(AppIcons.cancel, l.sellerWorkPhaseCancelled, tone: StateBarTone.neutral);
  }
}
