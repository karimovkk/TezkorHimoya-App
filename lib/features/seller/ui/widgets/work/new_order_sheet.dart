import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/case_countdown.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_badge.dart';
import 'package:tezkor_himoya_app/core/widgets/state_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';

import 'package:tezkor_himoya_app/features/seller/logic/work/answer_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/answer_queue.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/new_order_alert_state.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/home/client_question.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/home/seller_case_header.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/decision_card.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/seller_answer_bar.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/work_error_codes.dart';

/// Yangi buyurtma oynasi (egasi tanlovi «3», 2026-11-21; A variant —
/// tasdiqlangan v3 "Yangi buyurtma" kartasi pastki oynada): yangi buyurtma
/// kelganda ovoz va tebranish bilan pastdan chiqadi.
///
/// - Tepada jiringlayotgan qo'ng'iroqcha (fonsiz glif; past ekranda va katta
///   matnda yo'q) va sarlavha: "Sizga yangi buyurtma keldi" (taklif — "Sizga
///   mos yangi buyurtma", eslatma — "Javob uchun N daqiqa qoldi").
/// - Oq karta — bosh sahifadagi qaror kartasi bilan bir xil: ISH raqami,
///   "Mijoz", xizmat nomi (`serverText`), mijoz savoli (o'girilmaydi,
///   2 qator va "Batafsil"), "Javob bering · mm:ss" (ko'k, 5 daqiqadan kam
///   qolganda va muddat o'tganda qizil), [Rad etish] (oq) [Qabul qilish]
///   (ko'k) — yagona javob paneli ([SellerAnswerButtons]: qabul — tasdiq,
///   rad — sabablar oynasi; 409/muddat/403 qoidalari o'zgarmagan). Karta
///   bosilsa — buyurtma (yoki taklif) sahifasi.
/// - Past ekranda yoki katta matnda ([roomyMinHeight], ×1,15 dan katta)
///   tugmalar kartadan pastki yopishgan panelga chiqadi — javob doim surmasdan
///   ko'rinadi; karta esa suriladi. Javob kutilayotganda panelda tugmalar
///   ustida "Javob bering · mm:ss" qatori ham turadi (muddat ekrandan chiqib
///   ketmasin; kartadagi o'sha qator bu rejimda chizilmaydi), sarlavha
///   kichikroq.
/// - Javobdan keyin natija shu kartada ("Qabul qilindi" → "Buyurtmani
///   ochish"); boshqa joyda hal bo'lgan ([gone]) — "Endi javob kerak emas";
///   muddat o'tsa — "Javob muddati tugadi". Pastda "Keyinroq" (javobdan
///   keyin — "Yopish"), yana kutayotganlar bo'lsa — "Yana N ta · Barchasi".
/// - Buyurtma qaytarib olindi (2026-11-21, `assignment_revoked`: call-markaz
///   boshqa advokatga o'tkazdi — [revoked] yoki [AnswerState.isRevoked]):
///   "Buyurtma boshqa mutaxassisga o'tdi", javob tugmalari yo'q, karta
///   bosilmaydi; oyna [revokedCloseAfter] dan keyin o'zi yopiladi ([onClose]).
///
/// Hech narsa "…" bilan kesilmaydi.
class NewOrderSheet extends ConsumerStatefulWidget {
  const NewOrderSheet({
    super.key,
    required this.alert,
    required this.onOpen,
    required this.onClose,
    this.others = 0,
    this.gone = false,
    this.revoked = false,
  });

  final NewOrderAlert alert;

  /// Sahifa ochish (oyna yopiladi): buyurtma yoki taklif sahifasi, "Yangi" ro'yxati.
  final void Function(String route) onOpen;

  /// "Keyinroq" yoki "Yopish".
  final VoidCallback onClose;

  /// Yana nechta buyurtma javob kutmoqda.
  final int others;

  /// Buyurtma boshqa joyda hal bo'ldi (navbatdan chiqdi).
  final bool gone;

  /// Buyurtma shu advokatdan qaytarib olindi ([NewOrderAlertState.revoked]);
  /// berilmasa ham oyna [AnswerState.isRevoked] ni o'zi kuzatadi.
  final bool revoked;

  /// Qaytarib olingan buyurtma oynasi shuncha turib, o'zi yopiladi.
  static const revokedCloseAfter = newOrderRevokedFor;

  /// Shu balandlikdan (va oddiy matnda) — qo'ng'iroqcha va tugmalar kartaning
  /// ichida; pastroq ekranda yoki katta matnda — qo'ng'iroqchasiz, tugmalar
  /// pastki yopishgan panelda (javob doim surmasdan ko'rinadi).
  static const roomyMinHeight = 660.0;

  /// Matn kattaligi shundan oshsa — ixcham joylashuv ([roomyMinHeight] kabi).
  static const largeText = 1.15;

  /// Sarlavha: eslatma — "Javob uchun N daqiqa qoldi" (server aytgan yoki
  /// muddatdan hisoblangan), taklif — "Sizga mos yangi buyurtma", qolgani —
  /// "Sizga yangi buyurtma keldi".
  static String titleOf(AppLocalizations l, NewOrderAlert a, {DateTime? now}) {
    if (a.reason == NewOrderReason.reminder) {
      var minutes = a.minutesLeft;
      final due = a.item.deadlineAt;
      if (minutes == null && due != null) {
        final left = due.difference(now ?? DateTime.now().toUtc());
        minutes = left.isNegative ? 0 : (left.inSeconds / 60).ceil();
      }
      return l.newOrderSoonTitle(minutes ?? 0);
    }
    return a.item.source == AnswerSource.offer ? l.newOrderOfferTitle : l.newOrderArrivedTitle;
  }

  @override
  ConsumerState<NewOrderSheet> createState() => _NewOrderSheetState();
}

class _NewOrderSheetState extends ConsumerState<NewOrderSheet> {
  /// Muddat shu oynada o'tdi.
  bool _over = false;

  /// Qaytarib olingan buyurtma oynasini yopish taymeri.
  Timer? _closeTimer;

  @override
  void didUpdateWidget(NewOrderSheet old) {
    super.didUpdateWidget(old);
    if (old.alert.item.deadlineAt != widget.alert.item.deadlineAt) _over = false;
  }

  @override
  void dispose() {
    _closeTimer?.cancel();
    super.dispose();
  }

  /// Qaytarib olindi — [NewOrderSheet.revokedCloseAfter] dan keyin bir marta yopiladi.
  void _closeSoon() {
    if (_closeTimer != null) return;
    _closeTimer = Timer(NewOrderSheet.revokedCloseAfter, () {
      if (mounted) widget.onClose();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final media = MediaQuery.of(context);
    final item = widget.alert.item;
    final due = item.deadlineAt;
    final answer = ref.watch(
      answerProvider.select(
        (s) => (
          outcome: s.outcomeOf(item.id, deadline: due),
          refusal: s.forbiddenOf(item.id, deadline: due),
          revoked: s.isRevoked(item.id, deadline: due),
        ),
      ),
    );
    final canAct = ref.watch(sessionProvider.select((s) => DecisionCard.canAnswer(s, item.source)));
    final outcome = answer.outcome ?? item.outcome;
    // Qaytarib olindi (javob berilmagan bo'lsa): javobsiz, o'zi yopiladi.
    final revoked = outcome == null && (widget.revoked || answer.revoked);
    if (revoked) _closeSoon();
    final done = outcome != null || widget.gone || _over || revoked;
    final scale = media.textScaler.scale(16) / 16;
    final roomy = media.size.height >= NewOrderSheet.roomyMinHeight && scale <= NewOrderSheet.largeText;
    // Javob kutilmoqda (tugmalar ko'rinadi): ixcham rejimda sanoq panelga chiqadi.
    final answering = !done && canAct && answer.refusal == null;

    // Asosiy amal: javob paneli yoki (qabul qilingach) "Buyurtmani ochish".
    Widget? action;
    if (outcome == AnswerOutcome.accepted && item.source == AnswerSource.assignment) {
      action = WideButton(
        label: l.sellerWorkOpenOrder,
        icon: AppIcons.arrowForward,
        height: 48,
        onPressed: () => widget.onOpen(Routes.sellerOrder(item.id)),
      );
    } else if (!done && canAct && answer.refusal == null) {
      action = SellerAnswerButtons(
        orderId: item.id,
        offer: item.source == AnswerSource.offer,
        deadline: due,
        height: 48,
        // Natija umumiy javob holatidan shu kartada ko'rinadi.
        onAnswered: (_) {},
      );
    }
    final close = done
        ? WideButton(label: l.commonClose, kind: WideButtonKind.secondary, height: 48, onPressed: widget.onClose)
        : Center(
            child: TextButton(
              style: TextButton.styleFrom(minimumSize: const Size(120, 48)),
              onPressed: widget.onClose,
              child: Text(l.newOrderLater, textAlign: TextAlign.center),
            ),
          );
    final content = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (roomy) ...[
          Center(
            child: IconBadge(icon: AppIcons.duoBell, size: 56, animate: !reduceMotionOf(context)),
          ),
          const SizedBox(height: 6),
        ],
        Semantics(
          header: true,
          child: Text(
            NewOrderSheet.titleOf(l, widget.alert),
            textAlign: TextAlign.center,
            style: (roomy ? theme.textTheme.titleLarge : theme.textTheme.titleMedium)?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        SizedBox(height: roomy ? 16 : 10),
        _OrderCard(
          item: item,
          canAct: canAct,
          outcome: outcome,
          refusal: answer.refusal,
          gone: widget.gone || revoked,
          revoked: revoked,
          over: _over,
          // Ixcham rejimda javob qatori (sanoq) pastki panelda.
          answerBar: roomy || !answering,
          action: roomy ? action : null,
          onOpen: widget.onOpen,
          onExpired: () {
            if (mounted && !_over) setState(() => _over = true);
          },
        ),
        if (widget.others > 0 && !done) ...[
          const SizedBox(height: 10),
          _OthersRow(count: widget.others, onTap: () => widget.onOpen(Routes.sellerRequestsAt(Routes.sectionNew))),
        ],
        if (roomy) ...[const SizedBox(height: 8), close],
      ],
    );
    if (roomy) {
      return SafeArea(
        top: false,
        child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 12), child: content),
      );
    }
    // Past ekran / katta matn: karta suriladi, javob — doim ko'rinadigan oq
    // panelda (buyurtma sahifasidagi yopishgan panel bilan bir xil).
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Flexible(
          child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 12), child: content),
        ),
        SellerBottomPanel(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (answering) ...[_PanelClock(item: item), const SizedBox(height: 8)],
              if (action != null) ...[action, const SizedBox(height: 4)],
              close,
            ],
          ),
        ),
      ],
    );
  }
}

/// Oq karta: bosh qism, xizmat nomi, mijoz savoli va holat qatori (oddiy
/// ekranda — ostida javob paneli ham; qaror kartasi tili).
class _OrderCard extends StatelessWidget {
  const _OrderCard({
    required this.item,
    required this.canAct,
    required this.outcome,
    required this.refusal,
    required this.gone,
    required this.over,
    required this.action,
    required this.onOpen,
    required this.onExpired,
    this.answerBar = true,
    this.revoked = false,
  });

  final AnswerItem item;
  final bool canAct;
  final AnswerOutcome? outcome;
  final ApiError? refusal;
  final bool gone;
  final bool over;

  /// Qaytarib olindi (boshqa mutaxassisga o'tdi).
  final bool revoked;

  /// Javob kutilayotgandagi holat qatori kartada chiziladimi (ixcham rejimda
  /// u pastki panelda — [_PanelClock]).
  final bool answerBar;

  /// Karta ichidagi amal (null — amal pastki panelda yoki yo'q).
  final Widget? action;
  final void Function(String route) onOpen;
  final VoidCallback onExpired;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final source = DecisionCard.sourceLabel(l, item.source);
    final name = item.title.trim().isNotEmpty ? serverText(context, item.title.trim()) : source;
    final question = item.question.trim();
    final deadline = item.deadlineAt;
    final settled = outcome != null || gone;
    Widget state(BuildContext context, Duration? left) => _AnswerRows(
      item: item,
      left: left,
      canAct: canAct,
      outcome: outcome,
      refusal: refusal,
      gone: gone,
      revoked: revoked,
      over: over,
      action: action,
      answerBar: answerBar,
    );
    return AppCard(
      onTap: settled ? null : () => onOpen(item.route),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MergeSemantics(
            child: SellerCaseHeader(
              workId: DecisionCard.workIdOf(item),
              client: item.clientName,
              fallback: source,
              title: name,
            ),
          ),
          if (question.isNotEmpty) ...[const SizedBox(height: 10), ClientQuestion(question)],
          SizedBox(height: answerBar ? 14 : 0),
          if (deadline == null || settled)
            state(context, null)
          else
            CaseCountdown(until: deadline, warnBelow: CaseCountdown.lawyerWarn, onExpired: onExpired, builder: state),
        ],
      ),
    );
  }
}

/// Holat qatori (natija, boshqa joyda hal bo'lgan, muddat, ruxsat, faqat
/// o'qish, javob) va ostida amal. Holat almashsa — silliq o'tish.
class _AnswerRows extends StatelessWidget {
  const _AnswerRows({
    required this.item,
    required this.left,
    required this.canAct,
    required this.outcome,
    required this.refusal,
    required this.gone,
    required this.over,
    required this.action,
    this.answerBar = true,
    this.revoked = false,
  });

  final AnswerItem item;

  /// Qolgan vaqt; null — muddatsiz yoki hal bo'lgan.
  final Duration? left;
  final bool canAct;
  final AnswerOutcome? outcome;
  final ApiError? refusal;
  final bool gone;

  /// [gone] sababi — qaytarib olindi (boshqa mutaxassisga o'tdi).
  final bool revoked;
  final bool over;
  final Widget? action;

  /// false — javob kutilayotgan holat qatori bu yerda chizilmaydi (panelda).
  final bool answerBar;

  bool get _expired => over || (left != null && left == Duration.zero);

  String get _key {
    final o = outcome;
    if (o != null) return 'outcome-${o.name}';
    if (revoked) return 'revoked';
    if (gone) return 'gone';
    if (_expired) return 'over';
    if (refusal != null) return 'refused';
    return canAct ? 'answer' : 'read-only';
  }

  @override
  Widget build(BuildContext context) {
    final a = _expired && outcome == null ? null : action;
    // Ixcham rejim: javob qatori panelda — kartada faqat natija/holat qatorlari.
    if (!answerBar && _key == 'answer') return const SizedBox.shrink();
    final body = KeyedSubtree(
      key: ValueKey(_key),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _bar(context),
          if (a != null) ...[const SizedBox(height: 14), a],
        ],
      ),
    );
    if (reduceMotionOf(context)) return body;
    return AnimatedSize(
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      child: AnimatedSwitcher(duration: const Duration(milliseconds: 220), child: body),
    );
  }

  Widget _bar(BuildContext context) {
    final l = AppLocalizations.of(context);
    final o = outcome;
    if (o != null) return _outcome(context, l, o);
    if (revoked) {
      return StateBar(
        icon: AppIcons.group,
        title: l.newOrderLiveReassigned,
        text: l.newOrderRevokedText,
        tone: StateBarTone.neutral,
      );
    }
    if (gone) {
      return StateBar(
        icon: AppIcons.info,
        title: l.newOrderGoneTitle,
        text: l.newOrderGoneText,
        tone: StateBarTone.neutral,
      );
    }
    if (_expired) {
      return StateBar(
        icon: AppIcons.timer,
        title: l.sellerWorkRespondOver,
        text: l.sellerKitAnswerOverText,
        tone: StateBarTone.danger,
      );
    }
    final e = refusal;
    if (e != null) {
      return StateBar(
        icon: AppIcons.lock,
        title: workRefusalText(context, e, l.sellerWorkOrderForbidden),
        tone: StateBarTone.neutral,
      );
    }
    final time = left == null ? '' : answerClock(left!);
    if (!canAct) {
      return StateBar(
        icon: AppIcons.pauseCircle,
        title: l.sellerKitReadOnlyTitle,
        text: l.sellerKitReadOnlyText,
        time: time,
        tone: StateBarTone.neutral,
      );
    }
    return StateBar(
      icon: AppIcons.timer,
      title: l.sellerKitAnswerNow,
      text: item.source == AnswerSource.assignment ? l.sellerOrdersAnswerAssignHint : l.sellerOrdersAnswerOfferHint,
      time: time,
      tone: left == null ? StateBarTone.info : CaseCountdown.toneOf(context),
    );
  }

  Widget _outcome(BuildContext context, AppLocalizations l, AnswerOutcome o) => switch (o) {
    AnswerOutcome.accepted => StateBar(
      icon: AppIcons.success,
      title: l.sellerWorkAccepted,
      text: l.sellerWorkAcceptedText,
      tone: StateBarTone.info,
    ),
    AnswerOutcome.declined => StateBar(
      icon: AppIcons.cancel,
      title: l.sellerWorkDeclined,
      text: item.source == AnswerSource.assignment ? '' : l.sellerWorkDeclinedText,
      tone: StateBarTone.neutral,
    ),
    AnswerOutcome.taken => StateBar(icon: AppIcons.group, title: l.sellerWorkOrderTaken, tone: StateBarTone.neutral),
    AnswerOutcome.expired => StateBar(
      icon: AppIcons.timer,
      title: l.sellerWorkRespondOver,
      text: l.sellerWorkOrderExpired,
      tone: StateBarTone.danger,
    ),
    AnswerOutcome.forbidden => StateBar(
      icon: AppIcons.lock,
      title: refusal == null
          ? l.sellerWorkOrderForbidden
          : workRefusalText(context, refusal!, l.sellerWorkOrderForbidden),
      tone: StateBarTone.neutral,
    ),
  };
}

/// Ixcham rejimdagi pastki panelning sanoq qatori: "Javob bering · mm:ss"
/// (ko'k, 5 daqiqadan kam qolganda qizil) — tugmalar ustida, doim ko'rinadi.
class _PanelClock extends StatelessWidget {
  const _PanelClock({required this.item});

  final AnswerItem item;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final due = item.deadlineAt;
    if (due == null) {
      return StateBar(icon: AppIcons.timer, title: l.sellerKitAnswerNow, tone: StateBarTone.info);
    }
    return CaseCountdown(
      until: due,
      warnBelow: CaseCountdown.lawyerWarn,
      skipPastExpiry: true,
      builder: (context, left) => StateBar(
        icon: AppIcons.timer,
        title: l.sellerKitAnswerNow,
        time: answerClock(left),
        tone: CaseCountdown.toneOf(context),
      ),
    );
  }
}

/// "Yana N ta yangi buyurtma · Barchasi ›" — Buyurtmalar "Yangi" ro'yxati.
class _OthersRow extends StatelessWidget {
  const _OthersRow({required this.count, required this.onTap});

  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    l.newOrderOthers(count),
                    style: theme.textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  l.sellerHomeSeeAll,
                  style: theme.textTheme.titleSmall?.copyWith(color: cs.primary, fontWeight: FontWeight.w700),
                ),
                Icon(AppIcons.chevronRight, size: 18, color: cs.primary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
