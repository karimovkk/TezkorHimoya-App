import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/async_view.dart';
import 'package:tezkor_himoya_app/core/widgets/chats_button.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/empty_view.dart';
import 'package:tezkor_himoya_app/core/widgets/fade_slide_in.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_badge.dart';
import 'package:tezkor_himoya_app/core/widgets/notification_bell.dart';
import 'package:tezkor_himoya_app/core/widgets/help_action.dart';

import 'package:tezkor_himoya_app/features/orders/data/models/market_order.dart';
import 'package:tezkor_himoya_app/features/orders/logic/order_case.dart';
import 'package:tezkor_himoya_app/features/orders/logic/order_status.dart';
import 'package:tezkor_himoya_app/features/orders/logic/orders_controller.dart';
import 'package:tezkor_himoya_app/features/orders/logic/orders_state.dart';
import 'package:tezkor_himoya_app/features/orders/ui/widgets/order_filter_bar.dart';
import 'package:tezkor_himoya_app/features/orders/ui/widgets/order_list_skeleton.dart';
import 'package:tezkor_himoya_app/features/orders/ui/widgets/order_tile.dart';

/// Mijozning xizmat buyurtmalari (`GET /marketplace/me/orders?role_view=client`,
/// sahifalab, pastga yetganda keyingi sahifa).
///
/// - 2026-11-18 dan pastki menyudagi "Buyurtmalar" bo'limi: sarlavhada
///   "Xabarlar" (o'qilmaganlar soni bilan) va bildirishnomalar. iOS'da kontent
///   shisha menyu ostidan o'tadi — ro'yxat va bo'sh holat pastdan shuncha joy
///   qoldiradi.
/// - 2026-11-20 qayta dizayn ("Tanish karta" — foydalanuvchi: "o'zimizni icon
///   va dizaynga moslab chiq"): har faol buyurtma — bosh sahifadagi
///   tasdiqlangan "Jarayondagi ishlar" kartasi va xizmat nomi; yakunlangan va
///   bekor qilinganlar — ixcham karta ([OrderTile]).
/// - Tepada uchta kapsula: hammasi / faol / yakunlangan (bekor qilinganlar
///   bilan). Sonlar faqat butun ro'yxat yuklanganda.
/// - Saytda rasmiylashtirilishi kutilayotgan buyurtmalar ko'rsatilmaydi
///   ([OrdersState.visible]).
/// - Filtr ichida navbat mijozda bo'lgan buyurtmalar (davomini tanlash,
///   baholash) birinchi turadi — ularda to'liq ko'k tugma; qolgani
///   backend tartibida. Tepaga faqat birinchi sahifadagilar chiqadi: keyingi
///   sahifa yuklanganda o'qilayotgan kartalar sakramaydi. "Baholash" sahifani
///   baholash bo'limiga surib ochadi.
/// - Birinchi 6 tasi ketma-ket yumshoq chiqadi. Yuklanayotganda — skelet.
/// - Pastga tortib yangilash; buyurtma hodisalarida ro'yxat o'zi yangilanadi.
class OrdersScreen extends ConsumerStatefulWidget {
  const OrdersScreen({super.key});

  @override
  ConsumerState<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends ConsumerState<OrdersScreen> {
  OrderFilter _filter = OrderFilter.all;

  static bool _matches(OrderFilter f, MarketOrder o) {
    final stage = marketStageOf(o);
    return switch (f) {
      OrderFilter.all => true,
      OrderFilter.active => stage == MarketStage.pending || stage == MarketStage.active,
      OrderFilter.done => stage == MarketStage.completed || stage == MarketStage.cancelled,
    };
  }

  /// Filtrdagi buyurtmalar: navbat mijozda bo'lganlari birinchi, qolgani o'z
  /// tartibida. Tepaga faqat [head] (birinchi sahifa) ichidagilar chiqadi —
  /// keyingi sahifadagisi o'z joyida qoladi (ro'yxat tepasi sakramaydi).
  static List<MarketOrder> _ordered(Iterable<MarketOrder> orders, Set<String> head) {
    final now = DateTime.now().toUtc();
    final first = <MarketOrder>[];
    final rest = <MarketOrder>[];
    for (final o in orders) {
      (head.contains(o.id) && OrderCase.of(o).needsYouAt(now) ? first : rest).add(o);
    }
    return [...first, ...rest];
  }

  Future<void> _refresh() async {
    try {
      await ref.read(ordersProvider.notifier).refresh();
    } catch (e) {
      if (mounted) showErrorSnack(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final orders = ref.watch(ordersProvider);
    return Scaffold(
      appBar: AppBar(
        centerTitle: false,
        title: Text(l.ordersTitle),
        actions: const [ChatsButton(), NotificationBell(), SizedBox(width: 4), HelpAction()],
      ),
      body: AsyncView<OrdersState>(
        value: orders,
        onRetry: () => ref.invalidate(ordersProvider),
        loading: const OrderListSkeleton(),
        // Ko'rsatiladigani yo'q, keyingi sahifa ham yo'q — bo'sh holat (bor bo'lsa — ro'yxat oxirida "Yana").
        isEmpty: (s) => s.visible.isEmpty && !s.hasMore,
        empty: _NoOrders(onRefresh: _refresh),
        data: (s) => _list(context, s),
      ),
    );
  }

  Widget _list(BuildContext context, OrdersState s) {
    final notifier = ref.read(ordersProvider.notifier);
    final visible = s.visible;
    final shown = _ordered(visible.where((o) => _matches(_filter, o)), {for (final o in s.head) o.id});
    final counts = s.hasMore
        ? null
        : {for (final f in OrderFilter.values) f: visible.where((o) => _matches(f, o)).length};
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 2, 16, 8),
          child: OrderFilterBar(value: _filter, counts: counts, onChanged: (f) => setState(() => _filter = f)),
        ),
        Expanded(
          child: RefreshIndicator.adaptive(
            onRefresh: _refresh,
            child: NotificationListener<ScrollNotification>(
              onNotification: (n) {
                if (n.depth == 0 && n.metrics.extentAfter < 400 && s.hasMore && !s.loadingMore && s.moreError == null) {
                  unawaited(notifier.loadMore());
                }
                return false;
              },
              child: AnimatedSwitcher(
                duration: motionDurationOf(context, const Duration(milliseconds: 220)),
                switchInCurve: Curves.easeOut,
                switchOutCurve: Curves.easeIn,
                child: ListView.builder(
                  key: ValueKey(_filter),
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(16, 4, 16, 24 + bottom),
                  itemCount: shown.length + 1,
                  itemBuilder: (context, i) {
                    if (i == shown.length) {
                      return _Footer(
                        empty: shown.isEmpty,
                        loading: s.loadingMore,
                        failed: s.moreError != null,
                        hasMore: s.hasMore,
                        onMore: notifier.loadMore,
                      );
                    }
                    final o = shown[i];
                    void open() => context.push(Routes.order(o.id));
                    final tile = Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: OrderTile(
                        key: ValueKey(o.id),
                        order: o,
                        onTap: open,
                        onChat: o.canStartChat ? () => context.push(Routes.clientChat(o.roomId)) : null,
                        // "Baholash" — sahifa baholash bo'limiga surilgan holda; tanlash — o'sha amal
                        // ish kartasining darhol ostida.
                        onRate: () => context.push(Routes.orderRate(o.id)),
                      ),
                    );
                    // Faqat birinchi ekrandagilar ketma-ket chiqadi.
                    return i < 6
                        ? FadeSlideIn(
                            delay: Duration(milliseconds: 40 * i),
                            child: tile,
                          )
                        : tile;
                  },
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Hali birorta buyurtma yo'q: jonli "Buyurtmalar" belgisi, izoh va
/// "Xizmatlarni ko'rish" (Xizmatlar tabi — yo'nalish kartalari). Pastga tortib
/// yangilash shu holatda ham ishlaydi.
class _NoOrders extends StatelessWidget {
  const _NoOrders({required this.onRefresh});

  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    // Tab ildizi: iOS'da shisha menyu ostidagi joy — izoh ko'rinadigan qismda o'rtada.
    final bottom = MediaQuery.paddingOf(context).bottom;
    return RefreshIndicator.adaptive(
      onRefresh: onRefresh,
      child: LayoutBuilder(
        builder: (context, c) => SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.only(bottom: bottom),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: math.max(0.0, c.maxHeight - bottom)),
            child: EmptyView(
              icon: AppIcons.checklist,
              title: l.ordersEmptyTitle,
              message: l.ordersEmptyText,
              action: FilledButton.icon(
                style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12)),
                onPressed: () => context.go(Routes.lawyersFiltered(view: 'areas')),
                icon: const Icon(AppIcons.lawyersNav, size: 20),
                label: Text(l.ordersEmptyCta, textAlign: TextAlign.center),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Ro'yxat oxiri: filtrda buyurtma yo'qligi, keyingi sahifa yuklanishi yoki xatosi.
class _Footer extends StatelessWidget {
  const _Footer({
    required this.empty,
    required this.loading,
    required this.failed,
    required this.hasMore,
    required this.onMore,
  });

  final bool empty;
  final bool loading;
  final bool failed;
  final bool hasMore;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    if (loading) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Center(
          child: SizedBox.square(
            dimension: 24,
            child: CircularProgressIndicator(strokeWidth: 2.4, strokeCap: StrokeCap.round),
          ),
        ),
      );
    }
    return Column(
      children: [
        if (empty)
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 56, 24, 8),
            child: Column(
              children: [
                // `EmptyView` bilan bir o'lchamda (boshqa bo'sh holatlardan sakramasin).
                const IconBadge(icon: AppIcons.checklist, size: EmptyView.badgeSize),
                const SizedBox(height: EmptyView.badgeGap),
                Text(
                  l.ordersEmptyTab,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
        if (failed || (empty && hasMore))
          TextButton.icon(
            style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
            onPressed: onMore,
            icon: Icon(failed ? AppIcons.refresh : AppIcons.arrowDown, size: 18),
            label: Text(failed ? l.commonRetry : l.commonLoadMore),
          ),
        const SizedBox(height: 8),
      ],
    );
  }
}
