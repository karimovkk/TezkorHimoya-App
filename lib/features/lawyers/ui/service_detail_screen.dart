import 'dart:async';

import 'package:flutter/scheduler.dart' show SchedulerBinding, SchedulerPhase;
import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/router/open_route.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/security/app_lock_trip.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/empty_view.dart';
import 'package:tezkor_himoya_app/core/widgets/error_view.dart';
import 'package:tezkor_himoya_app/core/widgets/fade_slide_in.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/help_action.dart';

import 'package:tezkor_himoya_app/features/lawyers/data/models/market_seller.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/market_service.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/service_passport.dart';
import 'package:tezkor_himoya_app/features/lawyers/logic/category_tree_provider.dart';
import 'package:tezkor_himoya_app/features/lawyers/logic/display_names.dart';
import 'package:tezkor_himoya_app/features/lawyers/logic/lawyers_controller.dart';
import 'package:tezkor_himoya_app/features/lawyers/logic/lawyers_filter_controller.dart';
import 'package:tezkor_himoya_app/features/lawyers/logic/service_categories_provider.dart';
import 'package:tezkor_himoya_app/features/lawyers/logic/service_category_key.dart';
import 'package:tezkor_himoya_app/features/lawyers/logic/service_info_controller.dart';
import 'package:tezkor_himoya_app/features/lawyers/logic/service_offers.dart';
import 'package:tezkor_himoya_app/features/lawyers/logic/service_passport_provider.dart';
import 'package:tezkor_himoya_app/features/lawyers/logic/service_share.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/lawyers_labels.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/lawyers_style.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/widgets/service_about_sheet.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/widgets/service_detail_header.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/widgets/service_detail_skeleton.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/widgets/service_info_row.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/widgets/service_offers_section.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/widgets/service_provider_line.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/widgets/service_reviews_section.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/widgets/service_reviews_sheet.dart';

/// Xizmat sahifasi — faqat ma'lumot (namuna `design/references/image copy
/// 38.png`, joylashuvi va ilovaning o'z qismlari bilan).
///
/// Tepadan pastga:
/// 1. `AppBar`: orqaga; o'ngda "Ulashish" (faqat mutaxassis xizmatida —
///    web'dagi mutaxassis sahifasi). Sahifa boshi surilib ketgach — xizmat nomi.
/// 2. Bosh: kategoriya belgisi va qalin nom, ostida kategoriya; kim bajaradi
///    (mutaxassis — profilga o'tadi; [lawyerId] bo'sh — "Tezkor Himoya
///    tanlaydi").
/// 3. Ochiladigan qatorlar: "Xizmat ko'rsatish muddati" (bitta qiymat),
///    "Xizmatni olish uchun kerakli hujjatlar" (pasport).
/// 4. "Xizmat haqida batafsil ›" — pastdan oyna (tavsif, format, ijrochi,
///    mutaxassis izohi).
/// 5. Mutaxassis xizmatida — mutaxassis bahosi va sharhlari ("Batafsil" —
///    hamma sharhlar oynasi); tanlanmaganda — shu xizmatni ko'rsatadigan
///    mutaxassislar (Xizmatlar ro'yxatidagi faol filtrlar bilan).
///
/// Ma'lumot: [serviceInfoProvider], [servicePassportProvider] (ixtiyoriy),
/// mutaxassis tanlanmaganda — yuklangan Xizmatlar ro'yxati. Sahifa hech
/// qachon POST yubormaydi.
class ServiceDetailScreen extends ConsumerStatefulWidget {
  const ServiceDetailScreen({super.key, required this.lawyerId, required this.serviceId});

  /// Bo'sh — mutaxassis tanlanmagan xizmat.
  final String lawyerId;
  final String serviceId;

  @override
  ConsumerState<ServiceDetailScreen> createState() => _ServiceDetailScreenState();
}

class _ServiceDetailScreenState extends ConsumerState<ServiceDetailScreen> {
  /// Sahifa boshi va ro'yxat oynasi (`AppBar` dagi nom qachon chiqishini
  /// o'lchash uchun).
  final _headerKey = GlobalKey();
  final _viewportKey = GlobalKey();

  /// `AppBar` da xizmat nomi (sahifa boshi ekrandan chiqib ketgan). Alohida
  /// bildirgich: chegaradan o'tilganda faqat nom qayta quriladi.
  final _titled = ValueNotifier<bool>(false);

  @override
  void dispose() {
    _titled.dispose();
    super.dispose();
  }

  ServiceKey get _key => (lawyerId: widget.lawyerId, serviceId: widget.serviceId);

  bool get _auto => widget.lawyerId.isEmpty;

  /// Shu xizmatni ko'rsatadigan mutaxassislar: Xizmatlar ro'yxati shu xizmat bo'yicha.
  void _showSpecialists() {
    ref.read(lawyersFilterProvider.notifier).setService(widget.serviceId);
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.lawyers);
    }
  }

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(_auto ? Routes.lawyers : Routes.lawyer(widget.lawyerId));
    }
  }

  void _retry() {
    // Ro'yxat xatosi keshda qoladi — avval u qayta o'qiladi.
    if (_auto && ref.read(lawyersListProvider).hasError) ref.invalidate(lawyersListProvider);
    ref.invalidate(serviceInfoProvider(_key));
  }

  /// Tortib yangilash: eski ma'lumot qoladi, xato bo'lsa — qisqa xabar.
  Future<void> _refresh() async {
    ref.invalidate(servicePassportProvider(widget.serviceId));
    try {
      // Mutaxassis tanlanmagan xizmat va takliflar ro'yxatdan — avval u yangilanadi.
      if (_auto) await ref.read(lawyersListProvider.notifier).refresh();
      ref.invalidate(serviceInfoProvider(_key));
      await ref.read(serviceInfoProvider(_key).future);
    } catch (e) {
      if (mounted) showErrorSnack(context, e);
    }
  }

  /// [anchor] — tugmaning konteksti (iPad'da oyna shu tugmadan ochiladi).
  /// Tizim oynasi ochilmasa — matn va havola nusxalanadi.
  Future<void> _share(BuildContext anchor, MarketSeller seller, MarketService service) async {
    final l = AppLocalizations.of(anchor);
    final url = serviceShareUrl(lang: Localizations.localeOf(anchor).languageCode, sellerUserId: seller.userId);
    final text = '${l.lawyersServiceShareText(serverText(anchor, service.title), personName(seller.name))}\n$url';
    final box = anchor.findRenderObject();
    final origin = box is RenderBox && box.hasSize ? box.localToGlobal(Offset.zero) & box.size : null;
    if (AppLockTrip.blocking) return;
    AppLockTrip.expectReturn();
    try {
      await SharePlus.instance.share(ShareParams(text: text, subject: l.commonAppName, sharePositionOrigin: origin));
    } catch (_) {
      await Clipboard.setData(ClipboardData(text: text));
      if (anchor.mounted) showSnack(anchor, l.commonCopied);
    }
  }

  /// `AppBar` dagi nom (sahifa boshi ro'yxat oynasi tepasidan chiqib ketgan).
  void _measure() {
    var titled = false;
    final view = _viewportKey.currentContext?.findRenderObject();
    final box = _headerKey.currentContext?.findRenderObject();
    if (view is RenderBox && view.attached && view.hasSize && box is RenderBox && box.attached && box.hasSize) {
      titled = box.localToGlobal(Offset(0, box.size.height)).dy <= view.localToGlobal(Offset.zero).dy;
    }
    if (titled == _titled.value) return;
    // Xabar joylashuv paytida kelsa (o'lcham o'zgardi) — keyingi kadrda.
    if (SchedulerBinding.instance.schedulerPhase == SchedulerPhase.persistentCallbacks) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _measure();
      });
      return;
    }
    _titled.value = titled;
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final info = ref.watch(serviceInfoProvider(_key));
    // Tortib yangilash xato bilan tugasa ham eski ma'lumot qoladi.
    final s = info.value;
    final service = s?.service;
    final seller = s?.seller;
    final notFound = !_auto && !info.hasValue && info.error is ApiError && (info.error! as ApiError).isNotFound;

    // Sahifaning qolgan ma'lumoti — hammasi shu yerda kuzatiladi. Pasport
    // xizmat bilan parallel so'raladi (ixtiyoriy; xato — null).
    final passport = ref.watch(servicePassportProvider(widget.serviceId));
    final cats = ref.watch(serviceCategoriesProvider).value ?? const [];
    final rows = ref.watch(categoryRowsProvider).value ?? const [];

    // Mutaxassis tanlanmagan xizmat: uni ko'rsatadigan mutaxassislar (yuklangan ro'yxatdan).
    final offers = _auto && service != null
        ? filteredServiceOffers(
            items: ref.watch(lawyersListProvider).value?.items ?? const <MarketSeller>[],
            filter: ref.watch(lawyersFilterProvider),
            labels: sellerLabels(l),
            treeRows: rows,
            serviceId: service.id,
          )
        : const <ServiceOffer>[];
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _measure();
    });

    final Widget body;
    if (notFound) {
      body = EmptyView(
        icon: AppIcons.duoUser,
        title: l.lawyersDetailNotFound,
        message: l.lawyersDetailNotFoundText,
        action: OutlinedButton(onPressed: _back, child: Text(l.commonBack)),
      );
    } else if (info.hasError && !info.hasValue) {
      body = ErrorView(error: info.error, onRetry: _retry);
    } else if (s == null) {
      body = ServiceDetailSkeleton(auto: _auto);
    } else if (service == null) {
      body = EmptyView(
        icon: AppIcons.duoSearch,
        message: _auto ? l.lawyersServiceGone : l.lawyersServiceStale,
        action: OutlinedButton(onPressed: _back, child: Text(l.commonBack)),
      );
    } else {
      body = NotificationListener<ScrollNotification>(
        onNotification: (_) {
          _measure();
          return false;
        },
        child: RefreshIndicator.adaptive(
          onRefresh: _refresh,
          child: SingleChildScrollView(
            key: _viewportKey,
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.fromLTRB(16, 4, 16, 24 + MediaQuery.paddingOf(context).bottom),
            child: _content(
              context,
              info: s,
              service: service,
              passport: passport,
              categoryKey: serviceCategoryKey(service.categoryId, cats: cats, rows: rows),
              offers: offers,
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: service == null
            ? null
            : ValueListenableBuilder<bool>(
                valueListenable: _titled,
                builder: (context, titled, _) => AnimatedSwitcher(
                  duration: motionOf(context),
                  // Kalitsiz o'tish: tez surib-qaytarilganda ikkita bo'sh nom bir vaqtda so'nib
                  // turadi — standart (bola kaliti bilan) o'tish kalitlari takrorlanardi.
                  transitionBuilder: _fade,
                  child: titled
                      ? _BarTitle(key: const ValueKey('service-bar-title'), text: serverText(context, service.title))
                      : const SizedBox.shrink(),
                ),
              ),
        actions: [
          if (!_auto && seller != null && service != null)
            Builder(
              builder: (anchor) => IconButton(
                tooltip: l.lawyersServiceShare,
                icon: const Icon(AppIcons.share),
                onPressed: () => _share(anchor, seller, service),
              ),
            ),
          const HelpAction(),
        ],
      ),
      body: body,
    );
  }

  Widget _content(
    BuildContext context, {
    required ServiceInfo info,
    required MarketService service,
    required AsyncValue<ServicePassport?> passport,
    required String categoryKey,
    required List<ServiceOffer> offers,
  }) {
    final l = AppLocalizations.of(context);
    final seller = info.seller;
    final p = passport.value;

    // Bosh: belgi (kategoriya kaliti), nom, kategoriya va "Faqat advokat".
    final category = service.categoryTitle.isEmpty ? '' : serverText(context, categoryLabel(l, service.categoryTitle));
    final advokat = service.advokatRequired || (p?.advokatRequired ?? false);
    final meta = [if (category.isNotEmpty) category, if (advokat) l.lawyersServiceAdvokatOnly].join(' · ');

    // Muddat — bitta qiymat. Mutaxassis xizmatida — u belgilagan muddat (yo'q
    // bo'lsa katalogdagi odatiy muddat); tanlanmaganda — faqat katalog
    // (pasport) muddati: bitta mutaxassisniki emas, pasport kelguncha qator
    // ko'rinmaydi. Katalogdagi shoshilinch muddat ko'rsatilmaydi.
    final catalogTerm = passportDays(l, p?.standardDuration ?? '');
    final sellerTerm = _auto ? '' : deliveryLabel(l, service.deliveryMinutes);
    final term = sellerTerm.isNotEmpty ? sellerTerm : catalogTerm;
    final docs = p != null && p.documentsListed ? p.requiredDocuments : null;
    final note = _auto ? '' : service.experienceNote;
    // Oynada ko'rsatiladigan narsa bo'lsagina (noma'lum ijrochi kodi — yo'q).
    final about =
        (p != null &&
            (p.description.isNotEmpty ||
                p.format.isNotEmpty ||
                passportExecutorsLabel(l, p.executorTypes).isNotEmpty)) ||
        note.isNotEmpty;
    final title = serverText(context, service.title);

    var order = 0;
    // Bloklar ketma-ket yumshoq chiqadi (40 ms oraliq, ko'pi bilan 6 ta).
    Widget appear(Widget child) {
      final i = order++;
      return i < 6
          ? FadeSlideIn(
              delay: Duration(milliseconds: 40 * i),
              child: child,
            )
          : child;
    }

    final facts = <Widget>[
      if (term.isNotEmpty)
        ServiceInfoRow(
          key: const ValueKey('service-row-term'),
          icon: AppIcons.schedule,
          title: l.lawyersServiceTermTitle,
          summary: term,
        ),
      if (docs != null)
        ServiceInfoRow(
          key: const ValueKey('service-row-docs'),
          icon: AppIcons.document,
          title: l.lawyersServiceDocsTitle,
          summary: docs.isEmpty ? l.lawyersServiceDocsNone : l.lawyersServiceDocsCount(docs.length),
          child: docs.isEmpty ? null : _DocsList(docs: docs),
        ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        appear(
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              KeyedSubtree(
                key: _headerKey,
                child: ServiceDetailHeader(
                  title: title,
                  meta: meta,
                  image: categoryKey.isEmpty ? '' : categoryImage(categoryKey),
                  icon: categoryIcon(categoryKey),
                ),
              ),
              const SizedBox(height: 14),
              ServiceProviderLine(
                seller: seller,
                onTap: seller == null ? null : () => openRoute(context, Routes.lawyer(seller.userId)),
              ),
            ],
          ),
        ),
        // Pasport kelgach qatorlar silliq qo'shiladi (skeletsiz).
        _Grow(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < facts.length; i++) ...[SizedBox(height: i == 0 ? 20 : 10), appear(facts[i])],
              if (about) ...[
                const SizedBox(height: 2),
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: _MoreLink(
                    key: const ValueKey('service-about'),
                    label: l.lawyersServiceAbout,
                    onTap: () => ServiceAboutSheet.show(context, title: title, passport: p, sellerNote: note),
                  ),
                ),
              ],
            ],
          ),
        ),
        SizedBox(height: about ? 18 : 28),
        appear(
          seller != null
              ? ServiceReviewsSection(
                  seller: seller,
                  reviews: info.reviews,
                  onMore: () => ServiceReviewsSheet.show(context, seller: seller, reviews: info.reviews),
                )
              : ServiceOffersSection(
                  offers: offers,
                  onAll: _showSpecialists,
                  onOpen: (o) => context.push(Routes.lawyerService(o.seller.userId, widget.serviceId)),
                ),
        ),
      ],
    );
  }
}

/// `AppBar` dagi xizmat nomi (sahifa boshi surilib ketgach): kesilmaydi —
/// eng uzun so'z va butun nom panelga sig'guncha shrift kichrayadi (katta
/// matn ×1,3 gacha — to'liq nom sahifa boshida). Ekran o'quvchiga takrorlanmaydi.
/// Sarlavha almashinuvi: [AnimatedSwitcher] ning standart so'nishi, lekin
/// kalitsiz — har yozuv o'z tartib raqami bilan kalitlanadi (bo'sh nomlar
/// bir vaqtda ikkita bo'lsa ham kalitlar takrorlanmaydi).
Widget _fade(Widget child, Animation<double> animation) => FadeTransition(opacity: animation, child: child);

class _BarTitle extends StatelessWidget {
  const _BarTitle({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: kToolbarHeight - 8),
        // AppBar nomni bir qatorda "…" bilan kesadi — bu yerda o'raladi.
        child: DefaultTextStyle.merge(
          softWrap: true,
          overflow: TextOverflow.clip,
          child: FitText(
            text,
            minScale: 0.5,
            fitHeight: true,
            style: Theme.of(context).textTheme.titleMedium!.copyWith(fontWeight: FontWeight.w700, height: 1.2),
          ),
        ),
      ),
    ),
  );
}

/// Bola o'lchami o'zgarsa silliq o'sadi; "Harakatni kamaytirish"da — darhol
/// (`AnimatedSize` nol davomiylikda o'z joylashuvi ichida xato beradi).
class _Grow extends StatelessWidget {
  const _Grow({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => MediaQuery.disableAnimationsOf(context)
      ? child
      : AnimatedSize(
          duration: motionOf(context),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: child,
        );
}

/// Havola ("Xizmat haqida batafsil ›"): ko'k matn va "›", bosish maydoni
/// kamida 48 pt; matn o'ngga tekislanadi.
class _MoreLink extends StatelessWidget {
  const _MoreLink({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return Semantics(
      button: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  // O'ralsa ham matn eni — eng uzun qatoricha: "›" matnga yopishib turadi.
                  child: Text(
                    label,
                    textAlign: TextAlign.end,
                    textWidthBasis: TextWidthBasis.longestLine,
                    style: theme.textTheme.labelLarge?.copyWith(color: cs.primary),
                  ),
                ),
                const SizedBox(width: 2),
                Icon(AppIcons.chevronRight, size: 16, color: cs.primary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Kerakli hujjatlar ro'yxati (har biri — backend matni, ilova yozuvida).
class _DocsList extends StatelessWidget {
  const _DocsList({required this.docs});

  final List<String> docs;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final d in docs)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 1),
                  child: Icon(AppIcons.document, size: 18, color: cs.primary),
                ),
                const SizedBox(width: 10),
                Expanded(child: Text(serverText(context, d), style: theme.textTheme.bodyMedium?.copyWith(height: 1.4))),
              ],
            ),
          ),
      ],
    );
  }
}
