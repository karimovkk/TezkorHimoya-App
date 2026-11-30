import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/async_view.dart';
import 'package:tezkor_himoya_app/core/widgets/empty_view.dart';
import 'package:tezkor_himoya_app/core/widgets/fade_slide_in.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_badge.dart';
import 'package:tezkor_himoya_app/core/widgets/section_header.dart';
import 'package:tezkor_himoya_app/core/widgets/help_action.dart';

import 'package:tezkor_himoya_app/features/lawyers/data/models/market_seller_detail.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/market_service.dart';
import 'package:tezkor_himoya_app/features/lawyers/logic/display_names.dart';
import 'package:tezkor_himoya_app/features/lawyers/logic/lawyer_achievements_controller.dart';
import 'package:tezkor_himoya_app/features/lawyers/logic/lawyer_detail_controller.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/lawyers_style.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/widgets/achievements_section.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/widgets/lawyer_detail_bottom_bar.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/widgets/lawyer_detail_skeleton.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/widgets/rating_breakdown_section.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/widgets/review_tile.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/widgets/reviews_empty_card.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/widgets/seller_about_section.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/widgets/seller_header.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/widgets/seller_service_tile.dart';

/// Mutaxassis profili: `GET /marketplace/lawyers/{id}` (sharhlar bilan),
/// xizmatlar (`/services`), reyting tarkibi, yutuqlar, sharhlar.
///
/// - Tepada sarlavha kartasi; pastga aylantirilganda ism `AppBar` da
///   yumshoq paydo bo'ladi.
/// - Pastda qotirilgan panel — faqat mijoz bilan mutaxassis o'rtasida mavjud
///   xususiy chat bo'lsa: "Chatni ochish" ([privateChatRoomProvider]).
/// - Litsenziya raqami, ma'lumoti va tekshiruv holati ko'rsatilmaydi.
/// - Xizmat qatori → xizmat sahifasi ([Routes.lawyerService], faqat ma'lumot).
class LawyerDetailScreen extends ConsumerStatefulWidget {
  const LawyerDetailScreen({super.key, required this.lawyerId});

  final String lawyerId;

  @override
  ConsumerState<LawyerDetailScreen> createState() => _LawyerDetailScreenState();
}

class _LawyerDetailScreenState extends ConsumerState<LawyerDetailScreen> {
  final _scroll = ScrollController();

  /// Sarlavha kartasidan o'tilganda ism `AppBar` da ko'rinadi.
  final _titleShown = ValueNotifier(false);

  String get _id => widget.lawyerId;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() => _titleShown.value = _scroll.hasClients && _scroll.offset > 170);
  }

  @override
  void dispose() {
    _scroll.dispose();
    _titleShown.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    ref.invalidate(lawyerServicesProvider(_id));
    ref.invalidate(lawyerRatingProvider(_id));
    ref.invalidate(lawyerAchievementsProvider(_id));
    ref.invalidate(privateChatRoomProvider(_id));
    ref.invalidate(lawyerDetailProvider(_id));
    try {
      await ref.read(lawyerDetailProvider(_id).future);
    } catch (_) {
      // Xato ekranda ko'rsatiladi.
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final detail = ref.watch(lawyerDetailProvider(_id));
    final notFound = !detail.hasValue && detail.error is ApiError && (detail.error as ApiError).isNotFound;
    final d = detail.value;

    final user = ref.watch(sessionProvider).user;
    final seller = d?.seller;
    final services = seller == null
        ? const <MarketService>[]
        : ref.watch(lawyerServicesProvider(_id)).value ?? seller.services;
    // Mavjud xususiy chat — faqat mijoz va boshqa odamning profili.
    final chatCandidate = seller != null && (user?.isClient ?? false) && user?.id != seller.userId;
    final room = chatCandidate ? ref.watch(privateChatRoomProvider(seller.userId)).value : null;

    return Scaffold(
      appBar: AppBar(
        actions: const [HelpAction()],
        title: seller == null
            ? null
            : ValueListenableBuilder<bool>(
                valueListenable: _titleShown,
                builder: (context, shown, child) =>
                    AnimatedOpacity(opacity: shown ? 1 : 0, duration: motionOf(context), child: child),
                child: Text(personName(seller.name)),
              ),
      ),
      body: notFound
          ? EmptyView(
              icon: AppIcons.duoUser,
              title: l.lawyersDetailNotFound,
              message: l.lawyersDetailNotFoundText,
              action: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
                  foregroundColor: Theme.of(context).colorScheme.primary,
                ),
                onPressed: () => context.canPop() ? context.pop() : context.go(Routes.lawyersFiltered(view: 'all')),
                child: Text(l.lawyersDetailBack),
              ),
            )
          : AsyncView<MarketSellerDetail>(
              value: detail,
              onRetry: () => ref.invalidate(lawyerDetailProvider(_id)),
              loading: const LawyerDetailSkeleton(),
              data: (d) => RefreshIndicator.adaptive(
                onRefresh: _refresh,
                child: _Body(detail: d, scroll: _scroll, services: services),
              ),
            ),
      bottomNavigationBar: room == null
          ? null
          : LawyerDetailBottomBar(onChat: () => context.push(Routes.clientChat(room.id))),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.detail, required this.scroll, required this.services});

  final MarketSellerDetail detail;
  final ScrollController scroll;
  final List<MarketService> services;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final seller = detail.seller;
    final reviews = detail.reviews;
    var order = 0;
    // Bo'limlar ketma-ket yumshoq chiqadi (40 ms oraliq, ko'pi bilan 6 ta).
    Widget appear(Widget child) {
      final i = order++;
      return i < 6
          ? FadeSlideIn(
              delay: Duration(milliseconds: 40 * i),
              child: child,
            )
          : child;
    }

    return SingleChildScrollView(
      controller: scroll,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          appear(SellerHeader(seller: seller)),
          const SizedBox(height: 22),
          appear(SellerAboutSection(seller: seller)),
          appear(
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 22),
                SectionHeader(title: l.lawyersServicesTitle, padding: const EdgeInsets.only(bottom: 2)),
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    l.lawyersServicesLead,
                    style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                  ),
                ),
                AppCard(
                  padding: EdgeInsets.zero,
                  child: services.isEmpty
                      ? Padding(
                          padding: const EdgeInsets.all(16),
                          child: Row(
                            children: [
                              const IconBadge(icon: AppIcons.store, size: 46),
                              const SizedBox(width: 9),
                              Expanded(child: Text(l.lawyersServicesEmpty, style: theme.textTheme.bodyMedium)),
                            ],
                          ),
                        )
                      : Column(
                          children: [
                            for (var i = 0; i < services.length; i++) ...[
                              if (i > 0)
                                Divider(height: 1, indent: 68, color: cs.outlineVariant.withValues(alpha: 0.7)),
                              SellerServiceTile(
                                service: services[i],
                                onOpen: () => context.push(Routes.lawyerService(seller.userId, services[i].id)),
                              ),
                            ],
                          ],
                        ),
                ),
              ],
            ),
          ),
          // Bu ikki bo'lim bo'sh/xato bo'lsa ko'rinmaydi — oralig'i ham o'zida.
          appear(RatingBreakdownSection(sellerUserId: seller.userId, padding: const EdgeInsets.only(top: 22))),
          AchievementsSection(sellerUserId: seller.userId, padding: const EdgeInsets.only(top: 22)),
          const SizedBox(height: 22),
          appear(
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SectionHeader(
                  title: reviews.isEmpty ? l.lawyersReviewsTitle : '${l.lawyersReviewsTitle} · ${reviews.length}',
                ),
                if (reviews.isEmpty)
                  const ReviewsEmptyCard()
                else
                  for (final r in reviews) ...[
                    if (r != reviews.first) const SizedBox(height: 10),
                    ReviewTile(review: r),
                  ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
