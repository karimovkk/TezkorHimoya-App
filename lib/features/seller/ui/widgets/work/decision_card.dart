import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/router/open_route.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/case_card.dart';
import 'package:tezkor_himoya_app/core/widgets/case_countdown.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/line_fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/state_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';

import 'package:tezkor_himoya_app/features/seller/logic/work/answer_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/answer_queue.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/doc_pool_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/doc_pool_state.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/work_sections.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/home/client_question.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/home/seller_case_header.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/seller_answer_bar.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/work_error_codes.dart';

/// Sanoq matni: `mm:ss`, bir soatdan ko'p bo'lsa — `h:mm:ss` (raqamlar
/// sakramaydi — `tabularFigures`).
String answerClock(Duration left) {
  final total = left.isNegative ? 0 : left.inSeconds;
  final h = total ~/ 3600;
  final mm = ((total % 3600) ~/ 60).toString().padLeft(2, '0');
  final ss = (total % 60).toString().padLeft(2, '0');
  return h > 0 ? '$h:$mm:$ss' : '$mm:$ss';
}

/// Javob kutayotgan yangi buyurtma kartasi (v3 "A", egasi tasdiqlagan
/// prototip, 2026-11-21) — mijozning "Jarayondagi ishlar" kartasi tilida;
/// bosh sahifadagi "Yangi buyurtmalar"da va Buyurtmalar tabining "Yangi"
/// filtrida bir xil:
///
/// - boshi ([SellerCaseHeader], 2026-11-27): kichik kulrang "ISH #…", xizmat
///   nomi (`serverText`) va mijoz;
/// - mijoz savoli ([ClientQuestion]: 2 qator,
///   oxiri so'nadi, "Batafsil" — o'girilmaydi);
/// - holat qatori "Javob bering · mm:ss" ([CaseCountdown]): ko'k, 5 daqiqadan
///   kam qolganda va muddat o'tganda qizil (egasi qarori); izohi manbaga
///   qarab — biriktirish: "Vaqt tugasa, buyurtma boshqa mutaxassisga o'tadi",
///   taklif: "Boshqa mutaxassis ham qabul qilishi mumkin";
/// - [Rad etish] [Qabul qilish] — yagona javob paneli ([SellerAnswerButtons]:
///   buyurtma va taklif sahifalarida ham shu): qabul — pastki oynada tasdiq,
///   rad — sabablar oynasi ([showDeclineSheet]); javob umumiy
///   [answerProvider] orqali — natija hamma joyda bir xil (409, muddat, 403
///   qoidalari o'zgarmagan);
/// - javob bera olmasa (`accept_orders` yopiq) — faqat o'qish: tugmalar yo'q,
///   sababi kulrang qatorda; hujjat so'rovida — bitta "Ishni olish".
///
/// Karta bosilsa — buyurtma (marketplace) yoki taklif sahifasi.
class DecisionCard extends ConsumerWidget {
  const DecisionCard({
    super.key,
    required this.item,
    this.compact = false,
    this.dense = false,
    this.window,
    this.onExpired,
  });

  final AnswerItem item;

  /// Ro'yxatda (Buyurtmalar) — ko'rinish bir xil (savol 2 qatorgacha);
  /// avvalgi chaqiruvlar uchun qoldirilgan.
  final bool compact;

  /// Javob oynasi (avvalgi halqa uchun edi) — yangi kartada halqa yo'q;
  /// avvalgi chaqiruvlar uchun qoldirilgan.
  final Duration? window;

  /// Muddat shu kartada o'tganda (ro'yxatni yangilash uchun).
  final VoidCallback? onExpired;

  /// Ixcham (2026-11-28, Buyurtmalar sahifasi "tak tugi bilan"): nom va sanoq kapsulasi bir qatorda, mijoz,
  /// savol bir qatorda (oxiri so'nadi), ostida [Rad etish] [Qabul qilish] (44 pt); "Javob bering"
  /// qatori va izohi yo'q — sanoq kapsulada (5 daqiqadan kam qolganda qizil). Holatlar (natija, muddat,
  /// faqat o'qish, hujjat) — o'sha qatorlar.
  final bool dense;

  /// Shu buyurtmaga javob bera oladimi: biriktirish — `canAnswerAssignments`,
  /// taklif — `canAnswerOffers` (rol siyosati ham), hujjat — cheklanmagan.
  static bool canAnswer(SessionState s, AnswerSource source) => switch (source) {
    AnswerSource.assignment => canAnswerAssignments(s),
    AnswerSource.offer => canAnswerOffers(s),
    AnswerSource.document => !s.sellerLimited,
  };

  /// Buyurtmaning ish raqami (`MP-…`) — qaysi manbada bo'lsa.
  static String workIdOf(AnswerItem i) {
    for (final id in [i.order?.workId, i.offer?.workId, i.cabinet?.workId]) {
      if (id != null && id.trim().isNotEmpty) return id.trim();
    }
    return '';
  }

  /// Manba yozuvi (raqam bo'lmasa kartaning chap tepasida).
  static String sourceLabel(AppLocalizations l, AnswerSource s) => switch (s) {
    AnswerSource.assignment => l.sellerKitSourceAssignment,
    AnswerSource.offer => l.sellerKitSourceOffer,
    AnswerSource.document => l.sellerKitSourceDocument,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final id = item.id;
    final canAct = ref.watch(sessionProvider.select((s) => canAnswer(s, item.source)));
    final due = item.deadlineAt;
    final answer = ref.watch(
      answerProvider.select(
        (s) => (outcome: s.outcomeOf(id, deadline: due), refusal: s.forbiddenOf(id, deadline: due)),
      ),
    );
    final docDenied =
        item.source == AnswerSource.document &&
        ref.watch(docPoolProvider.select((v) => v.value?.outcomes[id] == DocClaimOutcome.denied));
    final source = sourceLabel(l, item.source);
    final title = item.title.trim().isNotEmpty ? serverText(context, item.title.trim()) : source;
    final question = item.question.trim();
    Widget state(BuildContext context, Duration? left) => _AnswerState(
      item: item,
      left: left,
      canAct: canAct,
      outcome: answer.outcome ?? item.outcome,
      refusal: answer.refusal,
      docDenied: docDenied,
    );
    final deadline = item.deadlineAt;
    if (dense) {
      Widget body(BuildContext context, Duration? left) => _DenseBody(
        item: item,
        title: title,
        question: question,
        left: left,
        onTap: item.source == AnswerSource.document ? null : () => openRoute(context, item.route),
        state: _AnswerState(
          item: item,
          left: left,
          canAct: canAct,
          outcome: answer.outcome ?? item.outcome,
          refusal: answer.refusal,
          docDenied: docDenied,
          dense: true,
        ),
      );
      return deadline == null
          ? body(context, null)
          : CaseCountdown(
              until: deadline,
              warnBelow: CaseCountdown.lawyerWarn,
              onExpired: onExpired,
              skipPastExpiry: true,
              builder: body,
            );
    }
    return CaseCard(
      onTap: item.source == AnswerSource.document ? null : () => openRoute(context, item.route),
      header: MergeSemantics(
        child: SellerCaseHeader(workId: workIdOf(item), client: item.clientName, fallback: source, title: title),
      ),
      title: question.isEmpty ? null : ClientQuestion(question),
      footerGap: 14,
      footer: [
        deadline == null
            ? state(context, null)
            : CaseCountdown(
                until: deadline,
                warnBelow: CaseCountdown.lawyerWarn,
                onExpired: onExpired,
                // Ochilganda o'tib bo'lgan muddat — yangilash so'ralmaydi (ro'yxat
                // qayta qurilganda har karta qayta-qayta so'rov yubormasin).
                skipPastExpiry: true,
                builder: state,
              ),
      ],
    );
  }
}

/// Ixcham karta tanasi: nom va sanoq kapsulasi, mijoz, savol (bir qator), holat va tugmalar.
class _DenseBody extends StatelessWidget {
  const _DenseBody({
    required this.item,
    required this.title,
    required this.question,
    required this.left,
    required this.state,
    this.onTap,
  });

  final AnswerItem item;
  final String title;
  final String question;
  final Duration? left;
  final Widget state;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final meta = item.clientName.trim();
    final workId = DecisionCard.workIdOf(item);
    final muted = theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant);
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: MergeSemantics(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Raqam bo'linmaydi: joy kam bo'lsa (katta matn) biroz kichrayadi.
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: AlignmentDirectional.centerStart,
                        child: Text(
                          workId.isNotEmpty ? '#$workId' : DecisionCard.sourceLabel(l, item.source),
                          maxLines: 1,
                          softWrap: false,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: cs.onSurfaceVariant,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                      const SizedBox(height: 2),
                      LineFitText(
                        title,
                        maxLines: 2,
                        style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      if (meta.isNotEmpty) ...[const SizedBox(height: 2), LineFitText(meta, maxLines: 3, style: muted)],
                    ],
                  ),
                ),
              ),
              if (left != null && item.outcome == null) ...[const SizedBox(width: 10), _TimerPill(left: left!)],
            ],
          ),
          // Savol bir qatorda (oxiri so'nadi, "Batafsil" — to'liq; mijozning so'zlari o'girilmaydi).
          if (question.isNotEmpty) ...[const SizedBox(height: 6), ClientQuestion(question, maxLines: 1)],
          const SizedBox(height: 12),
          state,
        ],
      ),
    );
  }
}

/// Javob muddati kapsulasi: soat belgisi va "mm:ss" (raqamlar sakramaydi); 5 daqiqadan kam qolganda va muddat
/// o'tganda — qizil.
class _TimerPill extends StatelessWidget {
  const _TimerPill({required this.left});

  final Duration left;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final warn = left <= CaseCountdown.lawyerWarn;
    final color = warn ? cs.error : cs.primary;
    return Semantics(
      label: '${l.sellerKitAnswerNow} ${answerClock(left)}',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: ShapeDecoration(color: color.withValues(alpha: 0.1), shape: const StadiumBorder()),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(AppIcons.timer, size: 15, color: color),
            const SizedBox(width: 4),
            Text(
              answerClock(left),
              style: theme.textTheme.labelLarge?.copyWith(
                color: color,
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Holat qatori va amallar (natija, muddat, ruxsat, faqat o'qish, javob).
/// Holat almashsa (javob berildi, muddat tugadi) — silliq o'tish; har
/// soniyadagi vaqt yangilanishi o'tish emas (kalit — holat turi).
class _AnswerState extends StatelessWidget {
  const _AnswerState({
    required this.item,
    required this.left,
    required this.canAct,
    required this.outcome,
    required this.refusal,
    required this.docDenied,
    this.dense = false,
  });

  /// Ixcham kartada: javob kutilganda faqat tugmalar (sanoq — kapsulada).
  final bool dense;

  final AnswerItem item;

  /// Qolgan vaqt; null — muddatsiz.
  final Duration? left;
  final bool canAct;
  final AnswerOutcome? outcome;
  final ApiError? refusal;
  final bool docDenied;

  bool get _over => left != null && left == Duration.zero;

  /// Holat turi (o'tish animatsiyasi kaliti).
  String get _stateKey {
    final o = outcome;
    if (o != null) return 'outcome-${o.name}';
    if (item.source == AnswerSource.document) return 'doc-$docDenied';
    if (_over) return 'over';
    if (refusal != null) return 'refused';
    return canAct ? 'answer' : 'read-only';
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final body = KeyedSubtree(
      key: ValueKey(_stateKey),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: _rows(context, l)),
    );
    // "Harakatni kamaytirish"da — darhol, o'tishsiz (0 davomiylikdagi AnimatedSize
    // o'z joylashuvi ichida qayta belgilanadi — Flutter xatosi).
    if (reduceMotionOf(context)) return body;
    return AnimatedSize(
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      child: AnimatedSwitcher(duration: const Duration(milliseconds: 220), child: body),
    );
  }

  List<Widget> _rows(BuildContext context, AppLocalizations l) {
    final time = left == null ? '' : answerClock(left!);
    final o = outcome;
    if (o != null) return _outcome(context, l, o);
    if (item.source == AnswerSource.document) {
      return [
        StateBar(icon: AppIcons.group, title: '', text: l.sellerKitDocHint, tone: StateBarTone.info),
        if (canAct && !docDenied) ...[const SizedBox(height: 14), _ClaimButton(item: item)],
        if (docDenied) ...[
          const SizedBox(height: 8),
          StateBar(icon: AppIcons.lock, title: l.sellerWorkOrderForbidden, tone: StateBarTone.neutral),
        ],
      ];
    }
    if (_over) {
      return [
        StateBar(
          icon: AppIcons.timer,
          title: l.sellerWorkRespondOver,
          text: l.sellerKitAnswerOverText,
          tone: StateBarTone.danger,
        ),
      ];
    }
    final e = refusal;
    if (e != null) {
      return [
        StateBar(
          icon: AppIcons.lock,
          title: workRefusalText(context, e, l.sellerWorkOrderForbidden),
          tone: StateBarTone.neutral,
        ),
      ];
    }
    if (!canAct) {
      // `accept_orders` yopiq: karta o'qish uchun, sanoq kulrang.
      return [
        StateBar(
          icon: AppIcons.pauseCircle,
          title: l.sellerKitReadOnlyTitle,
          text: l.sellerKitReadOnlyText,
          time: time,
          tone: StateBarTone.neutral,
        ),
      ];
    }
    // Ixcham karta: sanoq tepada kapsulada — bu yerda faqat tugmalar.
    if (dense) {
      return [
        SellerAnswerButtons(
          orderId: item.id,
          offer: item.source == AnswerSource.offer,
          deadline: item.deadlineAt,
          height: 44,
          onAnswered: (o) => _notify(context, o),
        ),
      ];
    }
    // 2026-11-27 (B1): taymer — bir qatorli ixcham bar, nima bo'lishi — ostida kulrang izoh.
    final theme = Theme.of(context);
    return [
      StateBar(
        icon: AppIcons.timer,
        title: l.sellerKitAnswerNow,
        time: time,
        tone: left == null ? StateBarTone.info : CaseCountdown.toneOf(context),
      ),
      const SizedBox(height: 6),
      Text(
        item.source == AnswerSource.assignment ? l.sellerOrdersAnswerAssignHint : l.sellerOrdersAnswerOfferHint,
        style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant, height: 1.35),
      ),
      const SizedBox(height: 12),
      SellerAnswerButtons(
        orderId: item.id,
        offer: item.source == AnswerSource.offer,
        deadline: item.deadlineAt,
        height: 48,
        onAnswered: (o) => _notify(context, o),
      ),
    ];
  }

  /// Javobdan keyin qisqa xabar (karta o'zi natijani ko'rsatadi).
  void _notify(BuildContext context, AnswerOutcome o) {
    final l = AppLocalizations.of(context);
    final text = switch (o) {
      AnswerOutcome.accepted => l.sellerWorkAccepted,
      AnswerOutcome.declined => l.sellerWorkDeclined,
      AnswerOutcome.taken => l.sellerWorkOrderTaken,
      AnswerOutcome.expired => l.sellerWorkOrderExpired,
      AnswerOutcome.forbidden => workRefusalText(
        context,
        ProviderScope.containerOf(context, listen: false).read(answerProvider).errors[item.id] ?? ApiError(403),
        l.sellerWorkOrderForbidden,
      ),
    };
    showSnack(context, text);
  }

  List<Widget> _outcome(BuildContext context, AppLocalizations l, AnswerOutcome o) {
    final assignment = item.source == AnswerSource.assignment;
    final bar = switch (o) {
      AnswerOutcome.accepted => StateBar(
        icon: AppIcons.success,
        title: l.sellerWorkAccepted,
        text: l.sellerWorkAcceptedText,
        tone: StateBarTone.info,
      ),
      AnswerOutcome.declined => StateBar(
        icon: AppIcons.cancel,
        title: l.sellerWorkDeclined,
        text: assignment ? '' : l.sellerWorkDeclinedText,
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
    return [
      bar,
      if (o == AnswerOutcome.accepted && assignment) ...[
        const SizedBox(height: 14),
        WideButton(
          label: l.sellerWorkOpenOrder,
          icon: AppIcons.arrowForward,
          kind: WideButtonKind.tonal,
          height: 48,
          onPressed: () => openRoute(context, Routes.sellerOrder(item.id)),
        ),
      ],
    ];
  }
}

/// Hujjat so'rovi: "Ishni olish" — birinchi olgan bajaradi (409 — boshqasi
/// oldi, 403 — ruxsat yo'q). Olingach yozuv sahifasi ochiladi.
class _ClaimButton extends ConsumerStatefulWidget {
  const _ClaimButton({required this.item});

  final AnswerItem item;

  @override
  ConsumerState<_ClaimButton> createState() => _ClaimButtonState();
}

class _ClaimButtonState extends ConsumerState<_ClaimButton> {
  bool _busy = false;

  Future<void> _claim() async {
    final doc = widget.item.doc;
    if (_busy || doc == null) return;
    final l = AppLocalizations.of(context);
    // Olingan yoki boshqasi olgan karta navbatdan darhol chiqadi — navigator
    // va xabarlar oldindan olinadi.
    final router = GoRouter.of(context);
    final messenger = ScaffoldMessenger.maybeOf(context);
    final codes = workErrorCodes(l);
    setState(() => _busy = true);
    try {
      final r = await ref.read(docPoolProvider.notifier).claim(doc);
      messenger
        ?..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(r == null ? l.sellerWorkDocClaimedByOther : l.sellerWorkDocClaimedOk)));
      if (r != null) unawaited(router.push(Routes.sellerDocument(r.recordId.isNotEmpty ? r.recordId : doc.id)));
    } catch (e) {
      if (mounted) showErrorSnack(context, e, codes: codes);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => WideButton(
    label: AppLocalizations.of(context).sellerWorkDocClaim,
    icon: AppIcons.handshake,
    busy: _busy,
    height: 48,
    onPressed: _busy ? null : _claim,
  );
}
