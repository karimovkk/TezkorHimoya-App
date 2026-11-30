import 'package:flutter/services.dart';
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
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/case_card.dart';
import 'package:tezkor_himoya_app/core/widgets/case_countdown.dart';
import 'package:tezkor_himoya_app/core/widgets/case_step_track.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/empty_view.dart';
import 'package:tezkor_himoya_app/core/widgets/error_view.dart';
import 'package:tezkor_himoya_app/core/widgets/fade_slide_in.dart';
import 'package:tezkor_himoya_app/core/widgets/info_capsule.dart';
import 'package:tezkor_himoya_app/core/widgets/line_fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/state_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/process_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';
import 'package:tezkor_himoya_app/core/widgets/help_action.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/models/open_offer.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/answer_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/offers_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/offers_state.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/work_sections.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/profile_options.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/seller_answer_bar.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/seller_order_case.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/seller_case_card.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/seller_case_line.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/seller_case_skeleton.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/seller_fact_row.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/work_error_codes.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/work_labels.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/home/seller_case_header.dart';

/// Yangi buyurtma taklifi (2026-11-21, v3 "A" — buyurtma sahifasi tilida):
///
/// - xizmat nomi va sana; ish kartasi — "ISH" raqami (bosilsa nusxalanadi),
///   advokat yo'lining 1-qadami (qabul) va javob muddati halqasi; holat
///   bir marta: "Javob bering · mm:ss" (ko'k; 5 daqiqadan kam qolganda va
///   muddat o'tganda qizil), javobdan keyin — natija;
/// - qabul qilingan marketplace taklifida — muvaffaqiyat belgisi va
///   "Buyurtmani ochish";
/// - "Mijoz savoli" (ochiq) va "Tafsilotlar" kapsulalari (xizmat, yo'nalish,
///   hudud, byudjet, sanalar);
/// - pastda yopishgan [Rad etish] [Qabul qilish] — javob berilmagan, ruxsat
///   bor va muddati o'tmagan taklifda (qabul — tasdiq oynasi, rad — sabablar).
///
/// Alohida GET yo'q — taklif `GET /orders` dan olinadi; ro'yxatda bo'lmasa
/// yoki boshqasi olgan bo'lsa — "endi mavjud emas" va "Buyurtmalar". Rol
/// siyosati yopgan bo'limda hech narsa so'ralmaydi.
///
/// Web: `portal/advocate/opportunities/page.tsx`, `OrderActions.tsx`,
/// `RespondTimer.tsx`.
class SellerOfferScreen extends ConsumerWidget {
  const SellerOfferScreen({super.key, required this.offerId});

  final String offerId;

  static AnswerOutcome? _fromOffer(OfferOutcome? o) => switch (o) {
    OfferOutcome.accepted => AnswerOutcome.accepted,
    OfferOutcome.declined => AnswerOutcome.declined,
    OfferOutcome.taken => AnswerOutcome.taken,
    OfferOutcome.expired => AnswerOutcome.expired,
    null => null,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final session = ref.watch(sessionProvider);
    final visible = visibleWorkSections(session).contains(WorkSection.offers);
    final value = visible ? ref.watch(offersProvider) : null;
    final appBar = AppBar(title: Text(l.sellerWorkOfferTitle), actions: const [HelpAction()]);
    if (value == null) {
      return Scaffold(
        appBar: appBar,
        body: EmptyView(icon: AppIcons.duoLock, message: l.sellerWorkNotAvailable),
      );
    }
    final s = value.value;
    if (s == null) {
      return Scaffold(
        appBar: appBar,
        body: value.hasError
            ? ErrorView(error: value.error, onRetry: () => ref.invalidate(offersProvider))
            : const SellerCaseDetailSkeleton(),
      );
    }
    final offer = s.items.where((o) => o.id == offerId).firstOrNull;
    final deadline = offer?.deadlineAt;
    // Natija shu javob muddatiga berilgan bo'lsagina (yangi muddat bilan qaytgan taklifga — yo'q).
    final answer = ref.watch(
      answerProvider.select(
        (s) => (outcome: s.outcomeOf(offerId, deadline: deadline), refusal: s.forbiddenOf(offerId, deadline: deadline)),
      ),
    );
    final outcome = answer.outcome ?? _fromOffer(s.outcomes[offerId]);
    if (offer == null || outcome == AnswerOutcome.taken) {
      return Scaffold(appBar: appBar, body: const _Gone());
    }
    final refusal = answer.refusal ?? s.forbidden[offerId];
    final bar = outcome == null && refusal == null && canAnswerOffers(session);
    Widget panel() => SellerBottomPanel(
      child: SellerAnswerButtons(
        orderId: offerId,
        offer: true,
        deadline: deadline,
        onAnswered: (o) => _answered(context, ref, o),
      ),
    );
    return Scaffold(
      appBar: appBar,
      // Muddat sahifa ochiq turganda o'tsa — tugmalar shu zahoti yopiladi (karta
      // "Javob muddati tugadi" deydi).
      bottomNavigationBar: !bar
          ? null
          : deadline == null
          ? panel()
          : CaseCountdown(
              until: deadline,
              builder: (context, left) => left > Duration.zero ? panel() : const SizedBox.shrink(),
            ),
      body: _OfferBody(offer: offer, outcome: outcome, refusal: refusal),
    );
  }

  void _answered(BuildContext context, WidgetRef ref, AnswerOutcome o) {
    final l = AppLocalizations.of(context);
    final text = switch (o) {
      AnswerOutcome.accepted => l.sellerWorkAccepted,
      AnswerOutcome.declined => l.sellerWorkDeclined,
      AnswerOutcome.taken => l.sellerWorkOrderTaken,
      AnswerOutcome.expired => l.sellerWorkOrderExpired,
      AnswerOutcome.forbidden => workRefusalText(
        context,
        ref.read(answerProvider).errors[offerId] ?? ApiError(403),
        l.sellerWorkOrderForbidden,
      ),
    };
    showSnack(context, text);
  }
}

/// Taklif endi yo'q (olingan yoki yopilgan): "Buyurtmalar" — yangi buyurtmalar.
class _Gone extends StatelessWidget {
  const _Gone();

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return EmptyView(
      icon: AppIcons.duoSearch,
      title: l.sellerWorkOfferGone,
      message: l.sellerWorkOfferGoneText,
      action: WideButton(
        label: l.shellRequests,
        icon: AppIcons.ordersNav,
        kind: WideButtonKind.secondary,
        onPressed: () => openRoute(context, Routes.sellerRequestsAt(Routes.sectionNew)),
      ),
    );
  }
}

class _OfferBody extends ConsumerWidget {
  const _OfferBody({required this.offer, required this.outcome, required this.refusal});

  final OpenOffer offer;
  final AnswerOutcome? outcome;
  final ApiError? refusal;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final o = offer;
    final service = o.serviceName.isNotEmpty ? serverText(context, o.serviceName) : '';
    // Taklifda `title` — mijoz savoli (bo'lsa); xizmat nomi bor va undan farq qilsagina savol
    // (qaror kartasidagi qoida), aks holda — buyurtma nomi.
    final question = service.isNotEmpty && o.title.isNotEmpty && o.title != o.serviceName ? o.title : '';
    final title = service.isNotEmpty ? service : serverText(context, o.title);
    Future<void> refresh() async {
      try {
        await ref.read(offersProvider.notifier).refresh();
      } catch (e) {
        if (context.mounted) showErrorSnack(context, e);
      }
    }

    final details = [
      if (service.isNotEmpty) service,
      if (o.areaKey.isNotEmpty) WorkLabels.area(l, o.areaKey),
    ].join(' · ');
    final sections = <(String, Widget, double)>[
      (
        'title',
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              header: true,
              child: LineFitText(
                title.isNotEmpty ? title : l.sellerWorkOfferTitle,
                maxLines: 3,
                style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700, height: 1.25),
              ),
            ),
            if (o.createdAt != null) ...[
              const SizedBox(height: 4),
              Text(
                l.sellerOrdersCreatedAt(formatDateTime(o.createdAt)),
                style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
            ],
          ],
        ),
        14,
      ),
      ('case', _OfferCard(offer: o, outcome: outcome, refusal: refusal), 12),
      if (outcome == AnswerOutcome.accepted) ('accepted', _Accepted(offer: o), 12),
      if (question.isNotEmpty)
        (
          'question',
          InfoCapsule(
            icon: AppIcons.chatText,
            title: l.sellerOrdersRowQuestion,
            initiallyOpen: true,
            child: Text(question, style: theme.textTheme.bodyMedium?.copyWith(height: 1.45)),
          ),
          10,
        ),
      (
        'details',
        InfoCapsule(
          icon: AppIcons.document,
          title: l.sellerWorkDetailsTitle,
          summary: details,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SellerFactRow(label: l.sellerWorkFactService, value: service),
              SellerFactRow(label: l.sellerWorkFactArea, value: o.areaKey.isEmpty ? '' : WorkLabels.area(l, o.areaKey)),
              SellerFactRow(label: l.sellerWorkFactRegion, value: o.region.isEmpty ? '' : regionLabel(l, o.region)),
              SellerFactRow(label: l.sellerWorkFactCreated, value: formatDateTime(o.createdAt)),
              SellerFactRow(label: l.sellerWorkFactDeadline, value: formatDateTime(o.deadlineAt)),
            ],
          ),
        ),
        10,
      ),
    ];
    final inset = MediaQuery.paddingOf(context).bottom;
    return RefreshIndicator.adaptive(
      onRefresh: refresh,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(16, 4, 16, 28 + inset),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < sections.length; i++)
              KeyedSubtree(
                key: ValueKey(sections[i].$1),
                child: Padding(
                  padding: EdgeInsets.only(bottom: i == sections.length - 1 ? 0 : sections[i].$3),
                  child: FadeSlideIn(
                    delay: Duration(milliseconds: 40 * i),
                    child: sections[i].$2,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Taklifning ish kartasi: raqam (nusxalanadi), qabul qadami (javob
/// muddati halqasi) va holat qatori — sanoq har soniyada (5 daqiqadan kam
/// qolganda va muddat o'tganda qizil).
class _OfferCard extends ConsumerWidget {
  const _OfferCard({required this.offer, required this.outcome, required this.refusal});

  final OpenOffer offer;
  final AnswerOutcome? outcome;
  final ApiError? refusal;

  /// Muddat oynasi taxmini shundan uzun bo'lsa — ishonchsiz (halqa yo'q).
  static const _maxWindow = Duration(hours: 3);

  double? _ring(DateTime now) {
    final d = offer.deadlineAt;
    final c = offer.createdAt;
    if (d == null || c == null) return null;
    final left = d.difference(now);
    if (left <= Duration.zero) return 0;
    final window = d.difference(c);
    if (window <= Duration.zero || window > _maxWindow) return null;
    return (left.inMilliseconds / window.inMilliseconds).clamp(0.0, 1.0).toDouble();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final deadline = offer.deadlineAt;
    final can = ref.watch(sessionProvider.select(canAnswerOffers));
    if (deadline == null || outcome != null) return _card(context, null, can);
    return CaseCountdown(
      until: deadline,
      warnBelow: CaseCountdown.lawyerWarn,
      builder: (context, left) => _card(context, left, can),
    );
  }

  Widget _card(BuildContext context, Duration? left, bool can) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final o = offer;
    final warn = left != null && CaseCountdown.warningOf(context);
    final labels = SellerOrderCase.trackLabels(l);
    final answered = outcome != null;
    Widget track = CaseStepTrack(
      step: answered && outcome == AnswerOutcome.accepted ? 2 : 1,
      labels: labels,
      images: SellerOrderCase.trackImages,
      semanticsLabel: l.sellerOrdersStepOf(1, labels[0]),
      ring: answered ? null : _ring(DateTime.now().toUtc()),
    );
    track = MediaQuery.withClampedTextScaling(maxScaleFactor: SellerCaseCard.trackMaxTextScale, child: track);
    if (warn && !answered) {
      track = Theme(
        data: theme.copyWith(
          colorScheme: cs.copyWith(primary: cs.error, onPrimary: cs.onError),
        ),
        child: track,
      );
    }
    final time = left == null ? '' : sellerClock(left);
    final over = left != null && left == Duration.zero;
    final e = refusal;
    // Qabul qilinganda holat kartadan keyingi muvaffaqiyat blokida (bir marta).
    final StateBar? bar;
    if ((e != null && outcome == null) || outcome == AnswerOutcome.forbidden) {
      bar = StateBar(
        icon: AppIcons.lock,
        title: e == null ? l.sellerWorkOrderForbidden : workRefusalText(context, e, l.sellerWorkOrderForbidden),
        tone: StateBarTone.neutral,
      );
    } else {
      bar = switch (outcome) {
        AnswerOutcome.accepted => null,
        AnswerOutcome.declined => StateBar(
          icon: AppIcons.cancel,
          title: l.sellerWorkDeclined,
          text: l.sellerWorkDeclinedText,
          tone: StateBarTone.neutral,
        ),
        AnswerOutcome.expired => StateBar(
          icon: AppIcons.timer,
          title: l.sellerWorkRespondOver,
          text: l.sellerWorkOrderExpired,
          tone: StateBarTone.danger,
        ),
        _ when over => StateBar(
          icon: AppIcons.timer,
          title: l.sellerWorkRespondOver,
          text: l.sellerKitAnswerOverText,
          tone: StateBarTone.danger,
        ),
        _ when !can => StateBar(
          icon: AppIcons.pauseCircle,
          title: l.sellerKitReadOnlyTitle,
          text: l.sellerKitReadOnlyText,
          time: time,
          tone: StateBarTone.neutral,
        ),
        _ => StateBar(
          icon: AppIcons.timer,
          title: l.sellerKitAnswerNow,
          text: l.sellerOrdersAnswerOfferHint,
          time: time,
          tone: warn ? StateBarTone.danger : StateBarTone.info,
        ),
      };
    }
    return CaseCard(
      header: SellerCaseHeader(
        workId: o.workId,
        client: '',
        onCopy: o.workId.isEmpty ? null : () => _copy(context, o.workId),
      ),
      track: track,
      footer: [?bar],
      footerGap: 14,
    );
  }

  static Future<void> _copy(BuildContext context, String workId) async {
    final l = AppLocalizations.of(context);
    await Clipboard.setData(ClipboardData(text: workId));
    if (context.mounted) showSnack(context, l.commonCopied);
  }
}

/// Qabul qilindi: muvaffaqiyat belgisi, izoh va (marketplace taklifida)
/// "Buyurtmani ochish" — buyurtma sahifasi shu sahifa o'rnida ochiladi.
class _Accepted extends StatelessWidget {
  const _Accepted({required this.offer});

  final OpenOffer offer;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return AppCard(
      padding: const EdgeInsets.fromLTRB(18, 22, 18, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Center(child: ProcessBadge(size: 80)),
          const SizedBox(height: 14),
          Text(
            l.sellerWorkAccepted,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(
            l.sellerWorkAcceptedText,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant, height: 1.4),
          ),
          if (offer.isMarketplace) ...[
            const SizedBox(height: 16),
            WideButton(
              label: l.sellerWorkOpenOrder,
              icon: AppIcons.arrowForward,
              // Taklif sahifasi o'rnida buyurtma sahifasi (orqaga — Buyurtmalarga).
              onPressed: () => context.pushReplacement(Routes.sellerOrder(offer.id)),
            ),
          ],
        ],
      ),
    );
  }
}
