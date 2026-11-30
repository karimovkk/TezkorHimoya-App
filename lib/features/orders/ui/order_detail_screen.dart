import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/calls/call_starter.dart';
import 'package:tezkor_himoya_app/core/doc_requests/widgets/doc_requests_attention_card.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/empty_view.dart';
import 'package:tezkor_himoya_app/core/widgets/error_view.dart';
import 'package:tezkor_himoya_app/core/widgets/fade_slide_in.dart';
import 'package:tezkor_himoya_app/core/widgets/info_capsule.dart';
import 'package:tezkor_himoya_app/core/widgets/skeleton.dart';
import 'package:tezkor_himoya_app/core/widgets/state_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';
import 'package:tezkor_himoya_app/core/widgets/help_action.dart';
import 'package:tezkor_himoya_app/core/widgets/order_view/order_view.dart';

import 'package:tezkor_himoya_app/features/orders/data/models/market_order.dart';
import 'package:tezkor_himoya_app/features/orders/logic/order_case.dart';
import 'package:tezkor_himoya_app/features/orders/logic/order_detail_controller.dart';
import 'package:tezkor_himoya_app/features/orders/logic/order_resolution_view.dart';
import 'package:tezkor_himoya_app/features/orders/logic/order_status.dart';
import 'package:tezkor_himoya_app/features/orders/ui/widgets/order_awaiting_card.dart';
import 'package:tezkor_himoya_app/features/orders/ui/widgets/order_call_actions.dart';
import 'package:tezkor_himoya_app/features/orders/ui/widgets/order_case_card.dart';
import 'package:tezkor_himoya_app/features/orders/ui/widgets/order_complaint_panel.dart';
import 'package:tezkor_himoya_app/features/orders/ui/widgets/order_facts_card.dart';
import 'package:tezkor_himoya_app/features/orders/ui/widgets/order_labels.dart';
import 'package:tezkor_himoya_app/features/orders/ui/widgets/order_list_skeleton.dart';
import 'package:tezkor_himoya_app/features/orders/ui/widgets/order_problem_panel.dart';
import 'package:tezkor_himoya_app/features/orders/ui/widgets/order_rating_panel.dart';
import 'package:tezkor_himoya_app/features/orders/ui/widgets/order_resolution_card.dart';
import 'package:tezkor_himoya_app/features/orders/ui/widgets/order_result_card.dart';
import 'package:tezkor_himoya_app/features/orders/ui/widgets/order_review_section.dart';
import 'package:flutter/services.dart';

/// Buyurtma tafsiloti (`GET /marketplace/me/orders/{id}`) — 2026-11-20 qayta
/// dizayn ("Tanish karta"), yuqoridan pastga:
///
/// 1. Odam kartasi: mutaxassis, xizmat nomi, "ISH" va raqam (bosilsa
///    nusxalanadi); ostida belgilar (himoyalangan chat).
/// 2. "Jarayon" — 4 qadam (so'rov · qabul · jarayonda · natija) vaqtlari bilan.
/// 3. Holat kartasi ([OrderCaseCard], boshsiz): holat qatori, mutaxassis
///    javobi sanog'i, yopilgan buyurtma uchun boshqa mutaxassis.
/// 4. Holatning o'z bo'limi (bo'lsa): operator taklifi (tanlov) yoki yopilgan
///    buyurtma, bekor qilish so'rovi, natija va baholash.
/// 5. Kapsula qatorlari: Buyurtma tafsilotlari (mutaxassis telefoni ham),
///    "Muammo bormi?" (faqat backend ruxsat bersa).
///
/// Pastda chat va mutaxassisga audio/video qo'ng'iroq ([OrderCallActions]).
/// Holat bir marta ko'rsatiladi: holatning o'z bo'limi bo'lsa (bekor qilish
/// so'rovi, operator qarori, tanlov), holat kartasida holat qatori yo'q. Ranglar — ko'k (navbat sizda / jarayonda), to'q (bajarildi), kulrang
/// (yopilgan), qizil faqat xato va muddati o'tganda. Chat tugmasi ekrandan
/// chiqsa — pastki panelda (xizmat sahifasidagidek). Pastga tortib
/// yangilanadi; buyurtma hodisalarida o'zi yangilanadi.
///
/// [focusRating] — ro'yxatdagi "Baholash"dan ochilgan: sahifa baholash
/// bo'limiga o'zi suriladi (natija undan oldin turadi).
class OrderDetailScreen extends ConsumerStatefulWidget {
  const OrderDetailScreen({super.key, required this.orderId, this.focusRating = false});

  final String orderId;
  final bool focusRating;

  @override
  ConsumerState<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends ConsumerState<OrderDetailScreen> {
  bool _refreshing = false;

  final _rateKey = GlobalKey();

  /// Baholash bo'limiga bir marta surildi ([OrderDetailScreen.focusRating]).
  bool _rateShown = false;

  Future<void> _refresh() async {
    if (_refreshing) return;
    setState(() => _refreshing = true);
    try {
      await ref.read(orderDetailProvider(widget.orderId).notifier).refresh();
    } catch (e) {
      if (mounted) showErrorSnack(context, e);
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  void _openChat(String roomId) => context.push(Routes.clientChat(roomId));

  /// Qo'ng'iroq tugadi — buyurtma qayta o'qiladi (holat, bog'lanish vaqti);
  /// xato jim (sahifa avvalgisini ko'rsatadi, hodisalar baribir yangilaydi).
  void _afterCall() {
    if (!mounted) return;
    unawaited(ref.read(orderDetailProvider(widget.orderId).notifier).refresh().catchError((Object _) {}));
  }

  /// Ro'yxatdagi "Baholash"dan ochilgan sahifa baholash bo'limiga bir marta suriladi.
  void _focusRating() {
    if (!widget.focusRating || _rateShown) return;
    final target = _rateKey.currentContext;
    if (target == null) return;
    _rateShown = true;
    Scrollable.ensureVisible(
      target,
      alignment: 0.05,
      duration: motionDurationOf(context, const Duration(milliseconds: 450)),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final value = ref.watch(orderDetailProvider(widget.orderId));
    final o = value.value;
    final c = o == null ? null : OrderCase.of(o);
    // Backend shu xonada qo'ng'iroqni rad etgan bo'lsa (403 …) — tugmalar yo'q.
    final callRefused = ref.watch(callRefusalsProvider.select((r) => o != null && r.contains(o.roomId)));
    final calls = c != null && OrderCallActions.shows(c, refused: callRefused);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && o != null) _focusRating();
    });
    return Scaffold(
      appBar: AppBar(actions: const [HelpAction()], title: Text(l.ordersDetailTitle)),
      body: value.when(
        skipLoadingOnRefresh: true,
        loading: () => const _DetailSkeleton(),
        error: (e, _) => e is OrderNotFoundException
            ? EmptyView(
                icon: AppIcons.duoSearch,
                title: l.ordersMissingTitle,
                message: l.ordersMissingText,
                action: OutlinedButton.icon(
                  // "Xizmat buyurtmalarim" — ro'yxatning o'zi (buyurtma bosh sahifa yoki
                  // bildirishnomadan ochilgan bo'lsa ham), orqaga qaytish emas.
                  onPressed: () => context.go(Routes.orders),
                  icon: const Icon(AppIcons.checklist, size: 20),
                  label: Text(l.ordersBackToList),
                ),
              )
            : ErrorView(error: e, onRetry: () => ref.invalidate(orderDetailProvider(widget.orderId))),
        data: (o) => _body(context, o, OrderCase.of(o), calls: calls),
      ),
      bottomNavigationBar: c == null ? null : _bottomBar(context, c, calls: calls),
    );
  }

  /// Pastki panel (2026-11-28, egasi namunasi): chapda dumaloq qo'ng'iroq (mumkin bo'lsa), o'ngda chat — buyurtmada
  /// chat bo'lsa doim (yakunlanganda — faqat o'qish uchun). Chat yo'q, qo'ng'iroq bor — panelda qo'ng'iroq tugmalari.
  Widget? _bottomBar(BuildContext context, OrderCase c, {required bool calls}) {
    final l = AppLocalizations.of(context);
    final o = c.order;
    final withChat = c.chat || c.chatView;
    if (!withChat && !calls) return null;
    if (!withChat) {
      return OrderBottomBar(
        main: OrderCallActions(c: c, onEnded: _afterCall),
      );
    }
    return OrderBottomBar(
      leading: calls ? OrderCallActions(c: c, round: true, onEnded: _afterCall) : null,
      main: c.chat
          ? WideButton(
              key: const ValueKey('order-chat-cta'),
              label: l.ordersOpenChat,
              icon: AppIcons.chat,
              onPressed: () => _openChat(o.roomId),
            )
          : WideButton(
              key: const ValueKey('order-chat-cta'),
              label: l.ordersViewChat,
              icon: AppIcons.chats,
              kind: WideButtonKind.tonal,
              onPressed: () => _openChat(o.roomId),
            ),
    );
  }

  Widget _body(BuildContext context, MarketOrder o, OrderCase c, {required bool calls}) {
    final sections = _sections(context, o, c, calls: calls);
    final bottom = MediaQuery.paddingOf(context).bottom;
    return RefreshIndicator.adaptive(
      onRefresh: _refresh,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(16, 4, 16, 28 + bottom),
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

  /// Ko'rinadigan bo'limlar (kalit, vidjet, ostidagi oraliq) — bo'sh bo'limlar qo'shilmaydi.
  /// [calls] — ish kartasida qo'ng'iroq tugmalari ([OrderCallActions.shows]).
  List<(String, Widget, double)> _sections(BuildContext context, MarketOrder o, OrderCase c, {required bool calls}) {
    final l = AppLocalizations.of(context);
    final phase = marketPhaseOf(o);
    final kind = c.kind;
    final done = kind == OrderCaseKind.done || kind == OrderCaseKind.rated;
    final feedback =
        done && (o.rating.canRate || o.rating.value > 0 || o.complaint.available || o.complaint.status.isNotEmpty)
        ? AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                OrderRatingPanel(order: o),
                OrderComplaintPanel(order: o, divider: o.rating.canRate || o.rating.value > 0),
              ],
            ),
          )
        : null;
    final result = done && OrderResultCard.shows(o) ? OrderResultCard(order: o) : null;
    final facts = OrderFactsCard.summary(context, o);

    // Holatga xos pastki joy (holat qatori, javob sanog'i …) — chat va qo'ng'iroq pastki panelda.
    final stateItems = _footer(context, c, DateTime.now().toUtc());
    final badges = [if (c.chat) OrderBadge(icon: AppIcons.chat, label: l.ordersBadgeChat)];
    return [
      // 2026-11-28 (egasi namunasi): odam kartasi, belgilar, "Jarayon" vaqtlari bilan.
      (
        'person',
        OrderPersonCard(
          name: OrderCaseCard.showSellerOf(c) ? c.seller : '',
          role: OrderCaseCard.showSellerOf(c) && c.seller.isNotEmpty ? l.ordersRowSpecialist : l.ordersCaseAssigning,
          service: o.title.isNotEmpty ? serverText(context, o.title) : '',
          codeLabel: l.ordersCase,
          code: o.workId,
          onCopy: o.workId.isEmpty ? null : () => _copy(o.workId),
        ),
        badges.isEmpty ? 18 : 12,
      ),
      if (badges.isNotEmpty) ('badges', OrderBadges(badges: badges), 20),
      ('timeline', OrderTimeline(title: l.ordersTimelineTitle, steps: _timeline(context, c)), 20),
      if (stateItems.isNotEmpty || c.deadline != null)
        (
          'case',
          OrderCaseCard(
            c: c,
            detail: true,
            headless: true,
            onExpired: kind == OrderCaseKind.awaiting ? _refresh : null,
            footer: (context, now) => _footer(context, c, now),
          ),
          stateItems.isEmpty ? 0 : 12,
        ),
      // Shu buyurtma advokati hujjat so'ragan bo'lsa (2026-11-21); bo'lmasa joy ham olmaydi.
      (
        'doc-requests',
        DocRequestsAttentionCard(
          lawyerUserId: o.lawyerUserId,
          lawyerName: o.lawyerName,
          padding: const EdgeInsets.only(bottom: 12),
        ),
        0,
      ),
      if (ResolutionView.of(o).involved) ('resolution', OrderResolutionCard(order: o), 12),
      if (OrderReviewSection.shows(o, phase)) ('review', OrderReviewSection(order: o, phase: phase), 12),
      // Avval natija (qisqa: matn va fayllar), keyin baholash — mijoz natijani ko'rib baholaydi.
      if (result != null) ('result', result, 12),
      if (feedback != null) ('feedback', KeyedSubtree(key: _rateKey, child: feedback), 12),
      if (OrderFactsCard.shows(o))
        (
          'details',
          InfoCapsule(
            icon: AppIcons.document,
            title: l.ordersRowDetails,
            summary: facts.isEmpty ? l.ordersFactsTitle : facts,
            child: OrderFactsCard(order: o),
          ),
          10,
        ),
      // "Jarayon tarixi" kapsulasi yo'q (2026-11-28): o'sha qadamlar vaqtlari bilan tepadagi "Jarayon"da.
      if (OrderProblemPanel.shows(o, phase))
        (
          'problem',
          InfoCapsule(
            icon: AppIcons.helpCenter,
            title: l.ordersReviewProblemTitle,
            summary: OrderProblemPanel.summary(l, o, phase),
            child: OrderProblemPanel(order: o, phase: phase),
          ),
          10,
        ),
    ];
  }

  /// Holatga xos pastki joy (2026-11-28 dan chat va qo'ng'iroq — pastki panelda, bu yerda takrorlanmaydi). Holatning
  /// o'z bo'limi pastda bo'lsa (bekor qilish so'rovi, operator qarori, tanlov), holat qatori yo'q.
  List<Widget> _footer(BuildContext context, OrderCase c, DateTime now) {
    final l = AppLocalizations.of(context);
    final o = c.order;
    final state = orderStateLine(l, c, now);
    final bar = StateBar(
      icon: state.icon,
      title: state.title,
      text: state.text,
      time: orderStateTime(l, c, now),
      tone: state.tone,
    );
    final readOnly = [if (c.chatView) _ReadOnlyNote(text: l.ordersChatReadOnly)];
    switch (c.kind) {
      case OrderCaseKind.request:
        // Kim tanlashi (qum soat odam kartasida).
        return [StateBar(icon: state.icon, title: '', text: state.text)];
      case OrderCaseKind.awaiting:
        return [OrderAwaitingCard(c: c, now: now)];
      case OrderCaseKind.choose || OrderCaseKind.resolving || OrderCaseKind.review:
        // Taklif, tanlov va bekor qilish so'rovi — o'z bo'limlarida (darhol pastda).
        return const [];
      case OrderCaseKind.starting || OrderCaseKind.working:
        return [bar];
      case OrderCaseKind.done || OrderCaseKind.rated:
        return readOnly;
      case OrderCaseKind.cancelled:
        // Operator yopgan buyurtma — o'z kartasida.
        final closed = ResolutionView.of(o).involved;
        return [
          if (!closed) bar,
          ...readOnly,
          WideButton(
            label: l.ordersCancelledFind,
            icon: AppIcons.search,
            kind: WideButtonKind.secondary,
            onPressed: () => context.go(Routes.lawyersFiltered(view: 'all')),
          ),
        ];
    }
  }

  /// "Jarayon" qadamlari (So'rov · Qabul · Jarayonda · Natija) vaqtlari bilan; bekor qilingan — so'rov va bekor.
  List<OrderTimelineStep> _timeline(BuildContext context, OrderCase c) {
    final l = AppLocalizations.of(context);
    final o = c.order;
    final labels = orderStepLabels(l);
    final now = DateTime.now().toUtc();
    final created = OrderTimelineStep(
      label: labels[0],
      value: l.ordersHistoryCreated,
      time: formatTime(o.createdAt),
      note: formatDate(o.createdAt),
      state: OrderTimelineState.done,
    );
    if (c.step == 0) {
      return [
        created,
        // Holatning o'zi (bekor, qaytarish) — o'z kartasida; bu yerda faqat qisqa yakun.
        OrderTimelineStep(label: labels[3], value: l.ordersPhaseCancelled, state: OrderTimelineState.current),
      ];
    }
    final allDone = c.kind == OrderCaseKind.rated || (c.kind == OrderCaseKind.done && !c.rateOpenAt(now));
    final current = allDone ? 4 : c.step - 1;
    OrderTimelineState at(int i) =>
        i < current ? OrderTimelineState.done : (i == current ? OrderTimelineState.current : OrderTimelineState.next);
    final accepted = current > 1 && !awaitingSeller(o);
    final due = o.expectedCompletedAt;
    return [
      OrderTimelineStep(label: labels[0], value: created.value, time: created.time, note: created.note, state: at(0)),
      OrderTimelineStep(
        label: labels[1],
        // Mutaxassis qabul qilgan (keyingi qadamga o'tilgan) yoki hali kutilmoqda.
        value: accepted ? l.ordersStatusAccepted : l.ordersTimelineWaiting,
        state: at(1),
      ),
      OrderTimelineStep(
        label: labels[2],
        // Holatning to'liq matni pastdagi holat kartasida — bu yerda qisqa "Kutilmoqda" (holat bir marta).
        value: o.startedAt != null ? l.ordersHistoryStarted : l.ordersTimelineWaiting,
        time: formatTime(o.startedAt),
        note: formatDate(o.startedAt),
        state: at(2),
      ),
      OrderTimelineStep(
        label: labels[3],
        value: o.completedAt != null && current >= 3 ? l.ordersPhaseCompleted : l.ordersTimelineWaiting,
        time: formatTime(o.completedAt ?? due),
        note: o.completedAt != null && current >= 3
            ? formatDate(o.completedAt)
            : (due == null ? '' : '${formatDate(due)} · ${l.ordersTimelineEstimated}'),
        state: at(3),
      ),
    ];
  }

  Future<void> _copy(String workId) async {
    final l = AppLocalizations.of(context);
    await Clipboard.setData(ClipboardData(text: workId));
    if (mounted) showSnack(context, l.commonCopied);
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

/// Tafsilot yuklanayotganda: sarlavha, ish kartasi va kapsula qatorlari shaklidagi skelet.
class _DetailSkeleton extends StatelessWidget {
  const _DetailSkeleton();

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        const Align(alignment: AlignmentDirectional.centerStart, child: Skeleton(width: 260, height: 22)),
        const SizedBox(height: 8),
        const Align(alignment: AlignmentDirectional.centerStart, child: Skeleton(width: 170, height: 12)),
        const SizedBox(height: 16),
        const OrderCardSkeleton(title: false),
        const SizedBox(height: 16),
        for (var i = 0; i < 3; i++) ...[const Skeleton(height: 64, radius: 20), const SizedBox(height: 10)],
      ],
    );
  }
}
