import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/doc_requests/widgets/doc_requests_section.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/router/open_route.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/lawyer_ai_access.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/action_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/empty_view.dart';
import 'package:tezkor_himoya_app/core/widgets/error_view.dart';
import 'package:tezkor_himoya_app/core/widgets/fade_slide_in.dart';
import 'package:tezkor_himoya_app/core/widgets/info_capsule.dart';
import 'package:tezkor_himoya_app/core/widgets/state_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';
import 'package:tezkor_himoya_app/core/widgets/help_action.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/models/seller_order.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/answer_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/checklist_rules.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/order_checklist_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/order_phase.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/seller_order_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/work_sections.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/seller_client_questions.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/case_ai_tools.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/complete_order_sheet.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/order_document_card.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/order_rules_capsule.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/reassignment_capsule.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/seller_answer_bar.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/seller_order_case.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/order_call_controller.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/seller_case_card.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/seller_case_line.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/seller_case_skeleton.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/seller_checklist_panel.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/seller_order_facts.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/seller_order_history.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/seller_order_missing.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/seller_order_problem.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/seller_order_result.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/seller_start_sheet.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/work_error_codes.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/order_call_buttons.dart';
import 'package:tezkor_himoya_app/core/widgets/order_view/order_view.dart';
import 'package:tezkor_himoya_app/core/widgets/process_sheet.dart';
import 'package:flutter/services.dart';

/// Marketplace buyurtmasi, advokat ko'rinishi (`GET /marketplace/me/orders/{id}`)
/// — 2026-11-21, v3 "A": mijozning tasdiqlangan buyurtma sahifasi naqshida,
/// yuqoridan pastga:
///
/// 1. Xizmat nomi va "Buyurtma berildi: …".
/// 2. Ish kartasi ([SellerCaseCard]): "ISH" raqami (bosilsa nusxalanadi,
///    ≥ 48 pt), "Mijoz", advokat yo'li (Qabul → Boshlash → Bajarish → Topshirish;
///    halqa — javob yoki topshirish muddati), holat bir marta ([StateBar]:
///    ko'k, 5 daqiqadan kam qolganda va muddat o'tganda qizil) va chat.
/// 3. Natija (topshirilgan bo'lsa, ochiq kapsula).
/// 4. Kapsulalar ([InfoCapsule]): Buyurtma tafsilotlari (PhoneGate), Mijoz
///    savoli, Nazorat ro'yxati (ish jarayonida — ochiq), Buyurtma hujjati
///    ([OrderDocumentSection], xizmat shabloni bo'lsa), Ijrochi qoidalari
///    ([OrderRulesSection]), Jarayon tarixi, Qayta biriktirish tarixi
///    ([ReassignmentSection]), "Muammo bormi?" (bekor qilishni so'rash, qaror,
///    bekor qilish). Ko'rinmagan kapsula joy olmaydi.
/// 5. Pastda yopishgan BITTA asosiy amal ([SellerBottomPanel]): javob
///    kutilmoqda — [Rad etish] [Qabul qilish]; ishga tayyor, boshlanmagan —
///    "Ishni boshlash"; jarayonda — "Natijani topshirish" (majburiy bandlar
///    qolsa yoki ish to'xtatilgan bo'lsa nofaol, sababi ustida yozilgan);
///    topshirilgan — tugma yo'q (holat qatorida — mijoz tasdig'i kutilmoqda).
/// 6. Sarlavhada "TH AI" ([WorkAiButton]) — buyurtma konteksti bilan.
/// 7. Buyurtma topilmasa — "topilmadi" ([SellerOrderMissing]).
///
/// Material dialog yo'q: qabul — pastki oynada tasdiq, rad etish — sabablar
/// oynasi, ishni boshlash, yakunlash, bekor qilish —
/// pastki oynalar. Biznes qoidalari o'zgarmagan (javob — umumiy
/// [answerProvider]: 409, muddat, 403; 403 dan keyin tegishli tugma
/// yashiriladi; 409 da buyurtma qayta o'qiladi). Rad etilgach buyurtma
/// ro'yxatdan chiqsa — "Siz bu buyurtmani rad etdingiz". Yangilash belgisi
/// yo'q — pastga tortib yangilanadi; buyurtma hodisalarida o'zi yangilanadi.
/// Tasdiqlanmagan hisobda hech narsa so'ralmaydi.
///
/// Buyurtma boshqa mutaxassisga o'tdi (2026-11-21, MOBILE §8 —
/// `marketplace.assignment_revoked`, [AnswerState.isRevoked]): javob
/// tugmalari chizilmaydi, ish kartasida "Buyurtma boshqa mutaxassisga o'tdi"
/// va bitta amal — "Yangi" buyurtmalar; sahifa bir marta qayta o'qiladi.
/// Buyurtma endi ko'rinmasa (404) yoki qayta o'qishda 403 bo'lsa — eski
/// ma'lumot va tugmalari qolmaydi: o'rnida shu holat (yoki "topilmadi").
///
/// Web: `components/marketplace/order/OrderDetailPage.tsx` (`view="seller"`).
class SellerOrderScreen extends ConsumerStatefulWidget {
  const SellerOrderScreen({super.key, required this.orderId});

  final String orderId;

  @override
  ConsumerState<SellerOrderScreen> createState() => _SellerOrderScreenState();
}

class _SellerOrderScreenState extends ConsumerState<SellerOrderScreen> {
  bool _refreshing = false;

  /// Qayta o'qishda 403: buyurtma endi bu hisobga ko'rinmaydi (boshqa
  /// mutaxassisga o'tgan) — eski ma'lumot va uning tugmalari ko'rsatilmaydi.
  /// Keyingi muvaffaqiyatli o'qishda olinadi.
  bool _gone = false;

  @override
  void initState() {
    super.initState();
    // Buyurtma qaytarib olindi: sahifa bir marta qayta o'qiladi (backend
    // 403 yoki 404 qaytarishi kutiladi — backend savoli).
    ref.listenManual(answerProvider.select((s) => s.revoked.containsKey(_id)), (was, now) {
      if (now && was != true) unawaited(_refresh(quiet: true));
    });
  }

  /// Sahifadagi katta nom sarlavha ostiga surilib ketdimi (2026-11-27, B4: shunda nom tepa qatorga chiqadi;
  /// avval tepada doim "Buyurtma", ostida katta nom — ikki sarlavha edi).
  final _pastTitle = ValueNotifier<bool>(false);

  @override
  void dispose() {
    _pastTitle.dispose();
    super.dispose();
  }

  /// Server rad etgan amallar (403) — tugmalari yashiriladi: `start`,
  /// `complete`, `cancel`, `review`.
  final _refused = <String>{};

  String get _id => widget.orderId;

  /// Buyurtma (ish jarayonida — nazorat ro'yxati ham) qayta o'qiladi.
  /// [quiet] — xato xabarsiz (amaldan keyingi yangilash).
  Future<void> _refresh({bool quiet = false}) async {
    if (_refreshing) return;
    _refreshing = true;
    try {
      await ref.read(sellerOrderProvider(_id).notifier).refresh();
      if (mounted && _gone) setState(() => _gone = false);
      final o = ref.read(sellerOrderProvider(_id)).value;
      if (o != null && SellerOrderView(o).showChecklist) {
        await ref.read(orderChecklistProvider(_id).notifier).reload();
      }
    } catch (e) {
      // 403: buyurtma endi ko'rinmaydi — eski tugmalar qolmasin (xabar ham shart emas).
      if (e is ApiError && e.isForbidden) {
        if (mounted) setState(() => _gone = true);
        return;
      }
      if (mounted && !quiet) showErrorSnack(context, e);
    } finally {
      _refreshing = false;
    }
  }

  void _refuse(String action) {
    if (mounted) setState(() => _refused.add(action));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final limited = ref.watch(sessionProvider.select((s) => s.sellerLimited));
    // TH AI buyurtma konteksti bilan (yopiq yoki rad etilgan bo'lsa — tugma o'zi chizilmaydi).
    final order = limited || _gone ? null : ref.watch(sellerOrderProvider(_id)).value;
    // Boshqa mutaxassisga o'tgan buyurtma uchun TH AI ham yo'q.
    final moved =
        order != null &&
        ref.watch(answerProvider.select((s) => s.isRevoked(_id, deadline: order.assignmentDeadlineAt)));
    final name = order == null
        ? ''
        : (order.title.isNotEmpty ? serverText(context, order.title) : l.sellerWorkOrderTitle);
    final appBar = AppBar(
      title: name.isEmpty
          ? Text(l.sellerWorkOrderTitle)
          : ValueListenableBuilder<bool>(
              valueListenable: _pastTitle,
              builder: (context, past, _) => AnimatedSwitcher(
                duration: motionDurationOf(context, const Duration(milliseconds: 180)),
                child: past
                    ? _BarTitle(key: const ValueKey('bar-title'), name: name, fallback: l.sellerWorkOrderTitle)
                    : const SizedBox.shrink(key: ValueKey('bar-empty')),
              ),
            ),
      actions: [
        if (order != null && !moved)
          WorkAiButton(route: sellerOrderAiRoute(order, phase: SellerOrderView(order).phase.name)),
        const HelpAction(),
      ],
    );
    if (limited) {
      return Scaffold(
        appBar: appBar,
        body: EmptyView(
          icon: AppIcons.duoLock,
          title: l.sellerV3KitLockOrdersTitle,
          message: l.sellerV3KitLockOrdersText,
          action: WideButton(
            label: l.sellerKitMenuVerify,
            icon: AppIcons.shieldCheck,
            onPressed: () => openRoute(context, Routes.onboarding),
          ),
        ),
      );
    }
    final value = ref.watch(sellerOrderProvider(_id));
    // Natija shu javob muddatiga berilgan bo'lsagina (buyurtma yangi muddat bilan
    // qaytadan javob kutsa — eski natija qo'llanmaydi).
    final due = value.value?.assignmentDeadlineAt;
    final answer = ref.watch(
      answerProvider.select(
        (s) => (
          outcome: s.outcomeOf(_id, deadline: due),
          refusal: s.forbiddenOf(_id, deadline: due),
          revoked: s.isRevoked(_id, deadline: due),
        ),
      ),
    );
    final gone = _gone || value.error is SellerOrderNotFound;
    Widget body;
    Widget? bottom;
    if (answer.revoked && (gone || (value.hasError && !value.hasValue))) {
      // Boshqa mutaxassisga o'tdi va endi ko'rinmaydi — sababi va "Yangi" buyurtmalar.
      body = const _Revoked();
    } else if (gone) {
      // Qayta o'qishda yo'qolgan buyurtma ham (eski qiymat saqlansa ham).
      body = answer.outcome == AnswerOutcome.declined ? const _Declined() : SellerOrderMissing(orderId: _id);
    } else if (value.hasValue) {
      final c = SellerOrderCase.of(value.requireValue);
      body = NotificationListener<ScrollNotification>(
        onNotification: (n) {
          if (n.depth == 0 && n.metrics.axis == Axis.vertical) _pastTitle.value = n.metrics.pixels > 64;
          return false;
        },
        child: _body(context, c, answer.outcome, answer.refusal, revoked: answer.revoked),
      );
      bottom = _bottomBar(context, c, answer.outcome, answer.refusal, revoked: answer.revoked);
    } else if (value.hasError) {
      body = ErrorView(error: value.error, onRetry: () => ref.invalidate(sellerOrderProvider(_id)));
    } else {
      body = const SellerCaseDetailSkeleton();
    }
    return Scaffold(appBar: appBar, body: body, bottomNavigationBar: bottom);
  }

  Widget _body(
    BuildContext context,
    SellerOrderCase c,
    AnswerOutcome? outcome,
    ApiError? refusal, {
    required bool revoked,
  }) {
    final l = AppLocalizations.of(context);
    final v = c.view;
    final o = c.order;
    final session = ref.watch(sessionProvider);
    // Pastda yopishgan amal bo'lsa — kartadagi chat tugmasi ikkinchi darajali.
    final sticky = _bottom(context, c, outcome, refusal, revoked: revoked) != null;
    final list = v.showChecklist ? ref.watch(orderChecklistProvider(o.id)) : null;
    final checklist = list != null && (list.isLoading || list.hasError || list.value != null);
    final questions =
        o.roomId.isNotEmpty &&
        sellerOrderChat(session, v) == 'open' &&
        !closedPhases.contains(v.phase) &&
        lawyerAiEntryOpen(ref);
    final chatState = sellerOrderChat(session, v);
    final badges = [
      // Rang qoidasi: faqat ko'k.
      if (chatState == 'open') OrderBadge(icon: AppIcons.chat, label: l.ordersBadgeChat),
    ];
    final sections = <(String, Widget, double)>[
      // 2026-11-28 (egasi namunasi): odam kartasi (mijoz), belgilar, "Jarayon" vaqtlari bilan.
      (
        'person',
        OrderPersonCard(
          name: o.clientName,
          role: l.sellerWorkFactClient,
          service: o.title.isNotEmpty ? serverText(context, o.title) : '',
          codeLabel: l.sellerOrdersCase,
          code: o.workId,
          onCopy: o.workId.isEmpty ? null : () => _copy(o.workId),
        ),
        badges.isEmpty ? 18 : 12,
      ),
      if (badges.isNotEmpty) ('badges', OrderBadges(badges: badges), 20),
      ('timeline', OrderTimeline(title: l.ordersTimelineTitle, steps: _timeline(context, c)), 20),
      (
        'case',
        SellerCaseCard(
          c: c,
          detail: true,
          headless: true,
          onExpired: c.kind == SellerOrderKind.awaiting
              ? () {
                  // Javob muddati o'tdi: tugmalar yopiladi, buyurtma qayta o'qiladi.
                  if (mounted) setState(() {});
                  unawaited(_refresh(quiet: true));
                }
              : null,
          footer: (context, left, warn) => _cardFooter(
            context,
            c,
            left,
            warn,
            outcome,
            refusal,
            session: session,
            sticky: sticky,
            revoked: revoked,
            // Pastki panelda asosiy amal (boshlash, topshirish) bo'lsa — chat kartada (och), bo'lmasa — panelda.
            chatInBar: !sticky,
          ),
        ),
        12,
      ),
      if (v.showResult)
        (
          'result',
          InfoCapsule(
            icon: AppIcons.sealCheckFill,
            title: l.sellerWorkResultTitle,
            summary: formatDateTime(o.completedAt),
            initiallyOpen: true,
            child: SellerOrderResult(order: o),
          ),
          10,
        ),
      (
        'details',
        InfoCapsule(
          icon: AppIcons.document,
          title: l.sellerOrdersRowDetails,
          summary: SellerOrderFacts.summary(context, o),
          child: SellerOrderFacts(order: o),
        ),
        10,
      ),
      if (o.note.isNotEmpty)
        (
          'question',
          InfoCapsule(
            icon: AppIcons.chatText,
            title: l.sellerOrdersRowQuestion,
            initiallyOpen: c.kind == SellerOrderKind.awaiting,
            child: Text(o.note, style: Theme.of(context).textTheme.bodyMedium?.copyWith(height: 1.45)),
          ),
          10,
        ),
      // TH AI "Mijozga savollar" (MD 2026-11-26 §5): chat ochiq, ish yopilmagan, TH AI rad etmagan.
      if (questions)
        (
          'ai-questions',
          InfoCapsule(
            icon: AppIcons.sparkle,
            title: l.sellerWorkAiQuestionsTitle,
            summary: l.sellerWorkAiQuestionsSummary,
            child: SellerClientQuestions(orderId: o.id, roomId: o.roomId),
          ),
          10,
        ),
      // Mijozdan hujjat so'rash (2026-11-21): ko'rinmasa ("ishlamayapti") joy ham olmaydi — oralig'i o'zida.
      if (o.clientUserId.isNotEmpty)
        (
          'doc-requests',
          DocRequestsSection.seller(
            clientUserId: o.clientUserId,
            clientName: o.clientName,
            canRequest: !closedPhases.contains(v.phase) && !v.showAssignment,
            gap: 10,
          ),
          0,
        ),
      if (checklist)
        (
          'checklist',
          InfoCapsule(
            icon: AppIcons.checklist,
            title: l.sellerWorkChecklistTitle,
            summary: SellerChecklistPanel.summary(l, list.value),
            initiallyOpen: v.checklistEditable,
            child: SellerChecklistPanel(view: v),
          ),
          10,
        ),
      ('order-document', OrderDocumentSection(c: c), 0),
      ('rules', OrderRulesSection(orderId: o.id), 0),
      (
        'history',
        InfoCapsule(
          icon: AppIcons.history,
          title: l.sellerOrdersRowHistory,
          summary: SellerOrderHistory.summary(l, c),
          child: SellerOrderHistory(c: c),
        ),
        10,
      ),
      ('reassignments', ReassignmentSection(order: o), 0),
      if (SellerOrderProblem.shows(v, _refused))
        (
          'problem',
          InfoCapsule(
            icon: AppIcons.helpCenter,
            title: l.sellerWorkCancelProblemTitle,
            summary: SellerOrderProblem.summary(l, v, _refused),
            initiallyOpen: v.reviewPending && !v.reviewResolved,
            child: SellerOrderProblem(view: v, refused: _refused, onRefused: _refuse),
          ),
          10,
        ),
    ];
    final inset = MediaQuery.paddingOf(context).bottom;
    return RefreshIndicator.adaptive(
      onRefresh: _refresh,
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
                    delay: Duration(milliseconds: 40 * (i < 6 ? i : 6)),
                    child: sections[i].$2,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// Ish kartasining pastki joyi: holat (bir marta) va chat. Pastda yopishgan
  /// asosiy amal bo'lsa — chat tugmasi och ko'k (ikkinchi darajali).
  List<Widget> _cardFooter(
    BuildContext context,
    SellerOrderCase c,
    Duration? left,
    bool warn,
    AnswerOutcome? outcome,
    ApiError? refusal, {
    required SessionState session,
    required bool sticky,
    required bool revoked,
    bool chatInBar = false,
  }) {
    final l = AppLocalizations.of(context);
    final viewer = session.user?.id ?? '';
    final o = c.order;
    final awaiting = c.kind == SellerOrderKind.awaiting;
    // Javob kutayotgan buyurtma boshqa mutaxassisga o'tdi: holat va bitta amal.
    if (awaiting && revoked) {
      return [
        StateBar(
          icon: AppIcons.group,
          title: l.newOrderLiveReassigned,
          text: l.newOrderRevokedText,
          tone: StateBarTone.neutral,
        ),
        WideButton(
          label: l.shellRequests,
          icon: AppIcons.ordersNav,
          kind: WideButtonKind.secondary,
          onPressed: () => openRoute(context, Routes.sellerRequestsAt(Routes.sectionNew)),
        ),
      ];
    }
    final SellerCaseLine line = awaiting && outcome == AnswerOutcome.forbidden && refusal != null
        ? (
            icon: AppIcons.lock,
            title: workRefusalText(context, refusal, l.sellerWorkOrderForbidden),
            text: '',
            time: '',
            tone: StateBarTone.neutral,
          )
        : sellerCaseLine(
            l,
            c,
            left: left,
            warn: warn,
            outcome: awaiting ? outcome : null,
            canAnswer: canAnswerAssignments(session),
            viewerId: viewer,
          );
    // Xabarlar hisobga yopiq bo'lsa (tasdiqlanmagan, `secure_chat` yopiq) — chat
    // tugmalari chizilmaydi (bosh sahifa va "Faol" ro'yxati bilan bitta qoida).
    final chat = sellerOrderChat(session, c.view);
    void open() => openRoute(context, Routes.sellerChat(o.roomId));
    return [
      StateBar(icon: line.icon, title: line.title, text: line.text, time: line.time, tone: line.tone),
      // Qo'ng'iroq tugmalari bor bo'lsa chat ular bilan bir qatorda ([_commMerged]). [chatInBar] — chat va qo'ng'iroq
      // pastki panelda (2026-11-28).
      // Qo'ng'iroq — pastki paneldagi dumaloq tugmada (2026-11-28), chat bu yerda yolg'iz.
      if (!chatInBar && chat == 'open')
        WideButton(
          label: l.sellerWorkOpenChat,
          icon: AppIcons.chat,
          kind: sticky ? WideButtonKind.tonal : WideButtonKind.primary,
          onPressed: open,
        ),
      if (!chatInBar && chat == 'view') ...[
        WideButton(label: l.sellerWorkViewChat, icon: AppIcons.chats, kind: WideButtonKind.tonal, onPressed: open),
        if (o.chatReadOnly) _ReadOnlyNote(text: l.sellerOrdersChatReadOnly),
      ],
    ];
  }

  /// "Jarayon" (Qabul · Boshlash · Bajarish · Topshirish) vaqtlari bilan; holatning to'liq matni — pastdagi kartada.
  List<OrderTimelineStep> _timeline(BuildContext context, SellerOrderCase c) {
    final l = AppLocalizations.of(context);
    final o = c.order;
    final labels = SellerOrderCase.trackLabels(l);
    final current = c.kind == SellerOrderKind.rated ? 4 : (c.step <= 0 ? 0 : c.step - 1);
    OrderTimelineState at(int i) =>
        i < current ? OrderTimelineState.done : (i == current ? OrderTimelineState.current : OrderTimelineState.next);
    final due = o.expectedCompletedAt;
    final delivered = o.completedAt != null && current >= 3;
    return [
      OrderTimelineStep(
        label: labels[0],
        value: l.ordersHistoryCreated,
        time: formatTime(o.createdAt),
        note: formatDate(o.createdAt),
        state: at(0),
      ),
      OrderTimelineStep(
        label: labels[1],
        value: o.startedAt != null ? l.ordersHistoryStarted : l.ordersTimelineWaiting,
        time: formatTime(o.startedAt),
        note: formatDate(o.startedAt),
        state: at(1),
      ),
      OrderTimelineStep(
        label: labels[2],
        value: current > 2 ? l.ordersPhaseCompleted : l.ordersTimelineWaiting,
        time: current > 2 ? '' : formatTime(due),
        note: current > 2 || due == null ? '' : '${formatDate(due)} · ${l.ordersTimelineEstimated}',
        state: at(2),
      ),
      OrderTimelineStep(
        label: labels[3],
        value: delivered ? l.ordersPhaseCompleted : l.ordersTimelineWaiting,
        time: formatTime(o.completedAt),
        note: formatDate(o.completedAt),
        state: at(3),
      ),
    ];
  }

  Future<void> _copy(String workId) async {
    final l = AppLocalizations.of(context);
    await Clipboard.setData(ClipboardData(text: workId));
    if (mounted) showSnack(context, l.commonCopied);
  }

  /// Pastki panel (2026-11-28, egasi namunasi): asosiy amal (javob, boshlash, topshirish) yoki — u bo'lmasa — chat;
  /// chapda dumaloq qo'ng'iroq (mumkin bo'lsa; javob kutilayotganda — yo'q, u yerda ikki tugma).
  Widget? _bottomBar(
    BuildContext context,
    SellerOrderCase c,
    AnswerOutcome? outcome,
    ApiError? refusal, {
    required bool revoked,
  }) {
    final l = AppLocalizations.of(context);
    final o = c.order;
    final session = ref.watch(sessionProvider);
    final calls = OrderCallButtons.viewOf(ref, o) == OrderCallView.buttons;
    final round = calls && c.kind != SellerOrderKind.awaiting ? OrderCallButtons(order: o, round: true) : null;
    final main = _bottom(context, c, outcome, refusal, revoked: revoked, leading: round);
    if (main != null) return main;
    final chat = sellerOrderChat(session, c.view);
    void open() => openRoute(context, Routes.sellerChat(o.roomId));
    if (chat == 'open' || chat == 'view') {
      return SellerBottomPanel(
        leading: round,
        note: chat == 'view' && o.chatReadOnly ? l.sellerOrdersChatReadOnly : '',
        child: WideButton(
          key: const ValueKey('seller-order-chat-cta'),
          label: chat == 'open' ? l.sellerWorkOpenChat : l.sellerWorkViewChat,
          icon: chat == 'open' ? AppIcons.chat : AppIcons.chats,
          kind: chat == 'open' ? WideButtonKind.primary : WideButtonKind.tonal,
          onPressed: open,
        ),
      );
    }
    if (calls) return SellerBottomPanel(child: OrderCallButtons(order: o));
    return null;
  }

  /// Pastda yopishgan BITTA asosiy amal (yo'q bo'lsa — null). Qaytarib
  /// olingan buyurtmada javob tugmalari yo'q.
  Widget? _bottom(
    BuildContext context,
    SellerOrderCase c,
    AnswerOutcome? outcome,
    ApiError? refusal, {
    required bool revoked,
    Widget? leading,
  }) {
    final l = AppLocalizations.of(context);
    final v = c.view;
    final o = c.order;
    if (c.kind == SellerOrderKind.awaiting) {
      final deadline = o.assignmentDeadlineAt;
      final over = deadline != null && !deadline.isAfter(DateTime.now().toUtc());
      final can = ref.watch(sessionProvider.select(canAnswerAssignments));
      if (revoked || outcome != null || refusal != null || over || !can) return null;
      return SellerBottomPanel(
        child: SellerAnswerButtons(orderId: o.id, deadline: deadline, onAnswered: _answered),
      );
    }
    // Server boshlashga ruxsat bergan bo'lsa (ish to'xtatilgan bo'lsa ham).
    if (v.showStart && !_refused.contains('start')) {
      return SellerBottomPanel(
        leading: leading,
        child: WideButton(label: l.sellerWorkStartTitle, icon: AppIcons.rocket, onPressed: () => _start(o)),
      );
    }
    if (v.canComplete && !_refused.contains('complete')) {
      final blockers = v.showChecklist ? checklistBlockers(ref.watch(orderChecklistProvider(o.id)).value).length : 0;
      final note = o.workPaused ? l.sellerWorkPausedHint : (blockers > 0 ? l.sellerWorkDeliverLeft(blockers) : '');
      return SellerBottomPanel(
        note: note,
        leading: leading,
        child: WideButton(
          label: l.sellerOrdersDeliverAction,
          icon: AppIcons.send,
          onPressed: note.isEmpty ? () => _deliver(o) : null,
        ),
      );
    }
    return null;
  }

  /// Javobdan keyin: qisqa xabar va buyurtma qayta o'qiladi (rad etilgani
  /// odatda boshqa ijrochiga o'tadi — sahifa "rad etdingiz" ko'rinishiga o'tadi).
  void _answered(AnswerOutcome outcome) {
    if (!mounted) return;
    final l = AppLocalizations.of(context);
    final text = switch (outcome) {
      AnswerOutcome.accepted => l.sellerWorkAccepted,
      AnswerOutcome.declined => l.sellerWorkDeclined,
      AnswerOutcome.taken => l.sellerWorkOrderTaken,
      AnswerOutcome.expired => l.sellerWorkOrderExpired,
      AnswerOutcome.forbidden => workRefusalText(
        context,
        ref.read(answerProvider).errors[_id] ?? ApiError(403),
        l.sellerWorkOrderForbidden,
      ),
    };
    showSnack(context, text);
    unawaited(_refresh(quiet: true));
  }

  Future<void> _start(SellerOrder o) async {
    final l = AppLocalizations.of(context);
    // Tasdiq oynasi (matn yo'q) — sudrab yopiladi; so'rov ketayotganda oyna o'zi ushlaydi.
    final r = await showActionSheet<SellerStartOutcome>(context, builder: (_) => SellerStartSheet(order: o));
    if (r == null || !mounted) return;
    if (r.refused) _refuse('start');
    final due = r.due;
    showSnack(context, r.started && due != null ? l.sellerWorkStartDoneDue(formatDateTime(due)) : r.message);
  }

  Future<void> _deliver(SellerOrder o) async {
    final l = AppLocalizations.of(context);
    final done = await showCompleteOrderSheet(context, o, onRefused: () => _refuse('complete'));
    // 2026-11-28 (15-band): "Natija topshirildi" — nishon va "Ajoyib!".
    if (done == true && mounted) {
      await showDoneSheet(context, title: l.sellerWorkCompleteDoneTitle, text: l.sellerWorkCompleteDoneText);
    }
  }
}

/// Faqat o'qish uchun chat izohi (qulf belgisi bilan).
class _ReadOnlyNote extends StatelessWidget {
  const _ReadOnlyNote({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Icon(AppIcons.lock, size: 14, color: cs.onSurfaceVariant),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(text, style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
        ),
      ],
    );
  }
}

/// Buyurtma boshqa mutaxassisga o'tdi va endi bu hisobga ko'rinmaydi
/// (`assignment_revoked`, keyin 403/404): sababi va "Yangi" buyurtmalar.
class _Revoked extends StatelessWidget {
  const _Revoked();

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return EmptyView(
      icon: AppIcons.group,
      title: l.newOrderLiveReassigned,
      message: l.newOrderRevokedText,
      action: WideButton(
        label: l.shellRequests,
        icon: AppIcons.ordersNav,
        kind: WideButtonKind.secondary,
        onPressed: () => openRoute(context, Routes.sellerRequestsAt(Routes.sectionNew)),
      ),
    );
  }
}

/// Advokat rad etgan buyurtma ro'yxatdan chiqdi (boshqa mutaxassisga beriladi).
class _Declined extends StatelessWidget {
  const _Declined();

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return EmptyView(
      icon: AppIcons.cancel,
      title: l.sellerOrdersDeclinedTitle,
      message: l.sellerOrdersDeclinedText,
      action: WideButton(
        label: l.shellRequests,
        icon: AppIcons.ordersNav,
        kind: WideButtonKind.secondary,
        onPressed: () => openRoute(context, Routes.sellerRequestsAt(Routes.sectionNew)),
      ),
    );
  }
}

/// Sarlavha qatoridagi xizmat nomi (sahifadagi katta nom surilib ketgach): 2 qatorgacha; sig'masa (tor ekran,
/// katta matn) — umumiy "Buyurtma" (nom hech qachon kesilmaydi).
class _BarTitle extends StatelessWidget {
  const _BarTitle({super.key, required this.name, required this.fallback});

  final String name;
  final String fallback;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700, height: 1.2);
    return LayoutBuilder(
      builder: (context, c) {
        final p = TextPainter(
          text: TextSpan(text: name, style: style),
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
          maxLines: 2,
        )..layout(maxWidth: c.maxWidth);
        final fits = !p.didExceedMaxLines && p.minIntrinsicWidth <= c.maxWidth;
        p.dispose();
        return Text(fits ? name : fallback, maxLines: 2, style: fits ? style : null);
      },
    );
  }
}
