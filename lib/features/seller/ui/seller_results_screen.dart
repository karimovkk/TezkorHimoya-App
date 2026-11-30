import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/router/open_route.dart';
import 'package:tezkor_himoya_app/core/router/redirect.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/capsule_filter_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/empty_view.dart';
import 'package:tezkor_himoya_app/core/widgets/error_view.dart';
import 'package:tezkor_himoya_app/core/widgets/fade_slide_in.dart';
import 'package:tezkor_himoya_app/core/widgets/filter_switcher.dart';
import 'package:tezkor_himoya_app/core/widgets/help_action.dart';

import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/public_profile.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/seller_account_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/seller_results.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/seller_stats.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/seller_order_case.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/cabinet_style.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/inline_error.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/page_title.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/home/seller_home_header.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/home/seller_stats_section.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/results/results_breakdown_card.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/results/results_client_tile.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/results/results_facts_card.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/results/results_order_tile.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/results/results_overview.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/results/results_rating_card.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/results/results_review_tile.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/results/results_skeleton.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/results/results_summary_card.dart';

/// "Natijalarim" sahifasi (egasi, 2026-11-21: "Natijalarim kartalari ustiga
/// bosilganda ichiga kirishi kerak, ma'lumotlarni ko'rish uchun") — bosh
/// sahifadagi uchta karta bosilganda ochiladi (`/s/results?tab=`, ildiz
/// navigatorida, pastki menyu ustida); faqat o'qish uchun.
///
/// Tepada bitta qator kapsula filtr ([CapsuleFilterBar] — Buyurtmalar tabidagi
/// uslub): Mijozlar · Buyurtmalar · Reyting.
///
/// - **Mijozlar** — katta son, o'sha 8 haftalik chiziq kattaroq
///   ([ResultsSummaryCard]) va mijozlar ro'yxati ([ResultsClientTile]: ism
///   backend bergan ko'rinishda, buyurtmalar soni, so'nggi sana, server ochgan
///   bo'lsa yashirilgan telefon); bosilsa — mijozning eng yangi buyurtmasi.
///   Ro'yxat boshida "Barchasi" — mijozlar bazasi (`/s/clients`, hisob ocha
///   olsa; 2026-11-23).
/// - **Buyurtmalar** — katta son, haftalik chiziq va olingan buyurtmalar
///   ([ResultsOrderTile]: ISH, xizmat, holat, sana); bosilsa —
///   buyurtma sahifasi.
/// - **Reyting** — backend bahosi ("Yangi" / "—"), 5 yulduz, baholar soni,
///   5…1 yulduz taqsimoti va izoh ([ResultsRatingCard]); "Reyting tarkibi" —
///   omillar, ulushlari va ballari oddiy chiziq bilan, yangi advokat izohi,
///   jarimalar ([ResultsBreakdownCard]); "Ko'rsatkichlar" — ro'yxatdagi o'rin
///   bali, yakunlangan buyurtmalar, o'rtacha javob vaqti, tasdiqlangan
///   tajriba va hisoblangan sana ([ResultsFactsCard]; hammasi `GET
///   /marketplace/me/rating` dan, ilova hisoblamaydi); ostida mijozlar
///   sharhlari va ularga javobingiz (ommaviy profil `reviews[]` — "Mijozlar
///   sizni qanday ko'radi" bilan bir manba; soxta sharh yo'q).
///
/// Ma'lumot — bosh sahifa kartalari bilan bitta manba ([sellerResultsProvider]):
/// son va ro'yxat doim mos. Holatlar: skelet, xato ("Qayta urinish"), bo'sh
/// ([EmptyView]), ma'lumot; tortib yangilash — ro'yxat va reyting (Reytingda
/// sharhlar ham), xato bo'lsa eski ma'lumot qoladi va qisqa xabar chiqadi.
/// Animatsiya faqat bo'lim almashganda (≤ 0,22 s, "Harakatni kamaytirish"da —
/// darhol); tinch turganda kadr yo'q. Tasdiqlanmagan hisob — qulf (so'rovsiz;
/// router ham bosh sahifaga qaytaradi).
class SellerResultsScreen extends ConsumerStatefulWidget {
  const SellerResultsScreen({super.key, this.tab = ''});

  /// Havoladagi bo'lim (`clients` | `orders` | `rating`; boshqasi — Mijozlar).
  final String tab;

  @override
  ConsumerState<SellerResultsScreen> createState() => _SellerResultsScreenState();
}

class _SellerResultsScreenState extends ConsumerState<SellerResultsScreen> {
  late SellerResultsTab _tab = SellerResultsTab.of(widget.tab);

  @override
  void didUpdateWidget(covariant SellerResultsScreen old) {
    super.didUpdateWidget(old);
    if (old.tab != widget.tab) _tab = SellerResultsTab.of(widget.tab);
  }

  Future<void> _refresh() async {
    try {
      await Future.wait([
        ref.read(sellerResultsProvider.notifier).refresh(),
        if (_tab == SellerResultsTab.rating) _refreshReviews(),
      ]);
    } catch (e) {
      if (mounted) showErrorSnack(context, e);
    }
  }

  /// Sharhlar (ommaviy profil): xatosi — sharhlar joyida, qisqa xabar emas.
  Future<void> _refreshReviews() {
    ref.invalidate(publicProfileProvider);
    return ref.read(publicProfileProvider.future).then<void>((_) {}, onError: (Object _) {});
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final limited = ref.watch(sessionProvider.select((s) => s.sellerLimited));
    final bar = CapsuleFilterBar<SellerResultsTab>(
      value: _tab,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      semanticLabel: l.sellerStatsTitle,
      onChanged: (t) => setState(() => _tab = t),
      items: [
        CapsuleFilter(value: SellerResultsTab.overview, label: l.sellerStatsOverview),
        CapsuleFilter(value: SellerResultsTab.clients, label: l.sellerStatsClients),
        CapsuleFilter(value: SellerResultsTab.orders, label: l.sellerStatsOrders),
        CapsuleFilter(value: SellerResultsTab.rating, label: l.sellerStatsRating),
      ],
    );
    final Widget pane = switch (_tab) {
      SellerResultsTab.overview => ResultsOverview(onRefresh: _refresh),
      SellerResultsTab.rating => _RatingPane(onRefresh: _refresh),
      final t => _ListPane(tab: t, onRefresh: _refresh),
    };
    return Scaffold(
      appBar: AppBar(actions: const [HelpAction()], title: PageTitle(l.sellerStatsTitle)),
      body: limited
          ? EmptyView(icon: AppIcons.duoLock, message: l.sellerStatsPageLocked)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Bo'lim tanlovi (filtr emas — bosh sahifadagi bosilgan karta ochadi):
                // bitta qator, almashganda mazmun silliq almashadi.
                Padding(padding: const EdgeInsets.only(top: 2, bottom: 8), child: bar),
                Expanded(
                  child: FilterSwitcher(filterKey: _tab, child: pane),
                ),
              ],
            ),
    );
  }
}

/// Ro'yxat qatori: ostidan 10 pt; birinchi oltitasi navbat bilan yumshoq chiqadi.
Widget _row(int i, Widget child) {
  final tile = Padding(padding: const EdgeInsets.only(bottom: 10), child: child);
  return i < 6 ? FadeSlideIn(delay: staggerOf(i), child: tile) : tile;
}

/// Sarlavha (bo'lim boshi kartasidan keyin, bosh sahifadagi oraliq bilan).
Widget _header(String title, {VoidCallback? onAll}) => Padding(
  padding: const EdgeInsets.only(top: 22 - SellerHomeHeader.inset),
  child: SellerHomeHeader(title: title, onAll: onAll),
);

/// Mijozlar yoki Buyurtmalar: bo'lim boshi va ro'yxat.
class _ListPane extends ConsumerWidget {
  const _ListPane({required this.tab, required this.onRefresh});

  final SellerResultsTab tab;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final async = ref.watch(sellerResultsProvider);
    final data = async.value;
    if (data == null) {
      if (async.hasError) {
        return ErrorView(error: async.error, onRetry: ref.read(sellerResultsProvider.notifier).retry);
      }
      return const ResultsSkeleton();
    }
    final viewer = ref.watch(sessionProvider.select((s) => s.user?.id ?? ''));
    final clients = tab == SellerResultsTab.clients;
    // "Mijozlaringiz · Barchasi" → mijozlar bazasi (`/s/clients`), hisob ocha olsa.
    final base =
        clients &&
        ref.watch(
          sessionProvider.select(
            (s) => appRedirect(session: s, consentRequired: false, path: Routes.sellerClients) == null,
          ),
        );
    final s = data.stats;
    final count = clients ? s.clients : s.orders;
    final rows = clients ? data.clients.length : data.orders.length;
    final head = ResultsSummaryCard(
      key: ValueKey('seller-results-summary-${tab.name}'),
      image: clients ? SellerStatsSection.clientsImage : SellerStatsSection.ordersImage,
      label: clients ? l.sellerStatsClients : l.sellerStatsOrders,
      value: SellerStatsSection.countText(count.value, capped: s.capped),
      note: clients ? l.sellerStatsPageClientsRecent(count.recent) : l.sellerStatsPageOrdersRecent(count.recent),
      series: count.series,
    );
    final capped = s.capped && rows > 0;
    final bottom = MediaQuery.paddingOf(context).bottom;
    return RefreshIndicator.adaptive(
      onRefresh: onRefresh,
      child: ListView.builder(
        key: ValueKey('seller-results-${tab.name}'),
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(16, 4, 16, 28 + bottom),
        itemCount: 2 + (rows == 0 ? 1 : rows) + (capped ? 1 : 0),
        itemBuilder: (context, i) {
          if (i == 0) return FadeSlideIn(child: head);
          if (i == 1) {
            return _header(
              clients ? l.sellerStatsPageClientsList : l.sellerStatsPageOrdersList,
              onAll: base ? () => openRoute(context, Routes.sellerClients) : null,
            );
          }
          if (rows == 0) {
            return EmptyView(
              key: ValueKey('seller-results-empty-${tab.name}'),
              icon: clients ? AppIcons.group : AppIcons.checklist,
              title: clients ? l.sellerStatsPageClientsEmptyTitle : l.sellerStatsPageOrdersEmptyTitle,
              message: clients ? l.sellerStatsPageClientsEmptyText : l.sellerStatsPageOrdersEmptyText,
            );
          }
          final k = i - 2;
          if (k == rows) return _CappedNote(count: rows);
          if (clients) {
            final c = data.clients[k];
            return _row(
              k,
              ResultsClientTile(
                key: ValueKey('seller-results-client-${c.key}'),
                client: c,
                onTap: () => openRoute(context, Routes.sellerOrder(c.lastOrderId)),
              ),
            );
          }
          final o = data.orders[k];
          return _row(
            k,
            ResultsOrderTile(
              key: ValueKey('seller-results-order-${o.id}'),
              c: SellerOrderCase.of(o),
              viewer: viewer,
              onTap: () => openRoute(context, Routes.sellerOrder(o.id)),
            ),
          );
        },
      ),
    );
  }
}

/// Uzun ro'yxat to'liq o'qilmagan ("500+"): ro'yxatda nechtasi borligi.
class _CappedNote extends StatelessWidget {
  const _CappedNote({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 4, 4, 0),
      child: Text(
        AppLocalizations.of(context).sellerStatsPageCappedNote(count),
        textAlign: TextAlign.center,
        style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
      ),
    );
  }
}

/// Reyting: backend bahosi va mijozlar sharhlari.
class _RatingPane extends ConsumerWidget {
  const _RatingPane({required this.onRefresh});

  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final viewer = ref.watch(sessionProvider.select((s) => s.user?.id ?? ''));
    final ratingAsync = ref.watch(sellerOwnRatingProvider);
    final rating = SellerStatsRating.fromAsync(ratingAsync, viewer: viewer);
    final profile = ref.watch(publicProfileProvider);
    final reviewsReady = profile.hasValue;
    void retryReviews() => ref.invalidate(publicProfileProvider);
    void retryRating() => ref.read(sellerResultsProvider.notifier).retryRating();
    // Ikkalasi ham o'qilmadi — butun sahifa xatosi.
    if (rating.kind == SellerStatsRatingKind.unknown && profile.hasError && !reviewsReady) {
      return ErrorView(
        error: ratingAsync.error ?? profile.error,
        onRetry: () {
          retryRating();
          retryReviews();
        },
      );
    }
    if (rating.kind == SellerStatsRatingKind.loading && !reviewsReady && !profile.hasError) {
      return const ResultsSkeleton(head: 236, rows: 3);
    }
    final view = profile.value;
    final reviews = view != null && view.listed ? view.profile.reviews : const <PublicReview>[];
    // Reyting tarkibi va ko'rsatkichlar — shu hisobning backend javobidan.
    final own = ratingAsync.value;
    final details = own != null && own.viewer == viewer ? own.rating : null;
    final Widget list;
    if (!reviewsReady) {
      list = profile.hasError
          ? AppCard(
              key: const ValueKey('seller-results-reviews-error'),
              child: InlineError(error: profile.error, onRetry: retryReviews),
            )
          : const ResultsSkeleton(head: 0, rows: 2, scroll: false);
    } else if (reviews.isEmpty) {
      list = EmptyView(
        key: const ValueKey('seller-results-empty-rating'),
        icon: AppIcons.star,
        title: l.lawyersReviewsEmpty,
        message: l.lawyersReviewsEmptyText,
      );
    } else {
      list = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [for (final (i, r) in reviews.indexed) _row(i, ResultsReviewTile(review: r))],
      );
    }
    final bottom = MediaQuery.paddingOf(context).bottom;
    return RefreshIndicator.adaptive(
      onRefresh: onRefresh,
      child: ListView(
        key: const ValueKey('seller-results-rating'),
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(16, 4, 16, 28 + bottom),
        children: [
          FadeSlideIn(
            child: ResultsRatingCard(
              key: const ValueKey('seller-results-summary-rating'),
              rating: rating,
              error: ratingAsync.error,
              onRetry: retryRating,
              distribution: reviews.isEmpty ? null : ratingDistributionOf(reviews.map((r) => r.rating)),
            ),
          ),
          if (details != null && ResultsBreakdownCard.hasContent(details)) ...[
            _header(l.sellerStatsBreakdownTitle),
            FadeSlideIn(
              delay: staggerOf(1),
              child: ResultsBreakdownCard(key: const ValueKey('seller-results-breakdown'), rating: details),
            ),
          ],
          if (details != null) ...[
            _header(l.sellerStatsFactsTitle),
            FadeSlideIn(
              delay: staggerOf(2),
              child: ResultsFactsCard(key: const ValueKey('seller-results-facts'), rating: details),
            ),
          ],
          if (!reviewsReady && !profile.hasError) ...[
            const SizedBox(height: 30),
            list,
          ] else ...[
            _header(l.lawyersReviewsTitle),
            list,
          ],
        ],
      ),
    );
  }
}
