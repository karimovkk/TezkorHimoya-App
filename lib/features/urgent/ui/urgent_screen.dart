import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/router/open_route.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/empty_view.dart';
import 'package:tezkor_himoya_app/core/widgets/error_view.dart';
import 'package:tezkor_himoya_app/core/widgets/fade_slide_in.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/section_header.dart';
import 'package:tezkor_himoya_app/core/widgets/help_action.dart';
import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_catalog.dart';
import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_kinds.dart';
import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_request.dart';
import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_service.dart';
import 'package:tezkor_himoya_app/features/urgent/logic/my_urgent_requests_controller.dart';
import 'package:tezkor_himoya_app/features/urgent/logic/urgent_catalog_controller.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/widgets/urgent_active_footer.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/widgets/urgent_banner.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/widgets/urgent_case_card.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/widgets/urgent_service_grid.dart';

/// "Tezkor navbatchi advokat" bosh sahifasi — `/c/urgent` (2026-11-21, egasi
/// tasdiqlagan v3: "mana shu yoqdi" — `build/previews/urgent_v3/landing_2col*.png`).
///
/// Tepadan pastga, boshqa hech narsa yo'q:
/// 1. AppBar — orqaga, "Tezkor navbatchi advokat" (sig'sa bir qatorda, tor
///    ekranda ikki qatorda — "…" yo'q), o'ngda "Mening so'rovlarim" (Buyurtmalar
///    tabidagi planshet belgisi, faol so'rovlar soni ko'k nishonda). Katalog
///    o'qilmasa ham turadi;
/// 2. ingichka ko'k banner ([UrgentBanner]): 24/7 · navbatchi advokat doim
///    aloqada · video, qo'ng'iroq yoki chat orqali;
/// 3. faol so'rov bo'lsa — "Faol so'rovlar · N" va "Barchasi ›", eng muhimi
///    ([topActive]: jonli qo'ng'iroq → advokat qidirilayotgani → qolganlari)
///    bosh sahifadagi "Jarayondagi ishlar" kartasida ([UrgentCaseCard.inline]) va
///    holatiga mos BITTA pastki joy ([UrgentActiveFooter]: jonli qo'ng'iroqda
///    "Uchrashuvga kirish", qidirilayotganda jonli lupa va kutish vaqti,
///    belgilangan uchrashuv vaqti yoki "Chatni ochish"). Katalog o'qilmasa ham ko'rinadi;
/// 4. "Xizmatlar" — 2 ustunli oq kartalar ([UrgentServiceGrid]: glif va nom),
///    har xizmat alohida ([serviceOrder]); bosilsa — shu xizmat haqida
///    ma'lumot sahifasi (`Routes.urgentNew(kind)`).
///
/// Olib tashlangan (qaytarilmaydi): kechagi "bitta sahifa" (tur qatorlari,
/// vaziyat va yuborish shu yerda edi — endi forma alohida), gradient "hero" va
/// shart katakchalari, "Qanday ishlaydi", har kartadagi "NAVBATCHI ADVOKAT",
/// pastdagi "Mening so'rovlarim" qatori.
///
/// Holatlar: katalog yuklanayotganda — kartalar skeleti (banner va sarlavhalar
/// joyida), xato — "Qayta urinish", bo'sh katalog — izoh va "Qayta urinish";
/// pastga tortib yangilash (faol so'rovlar jim, katalog xatosi — qisqa xabar).
class UrgentScreen extends ConsumerWidget {
  const UrgentScreen({super.key});

  /// Xizmat kartalari tartibi (2026-11-21, egasi): shoshilinch
  /// videokonsultatsiya, YTH bo'yicha konsultatsiya, advokat bilan
  /// videokonsultatsiya, chat orqali konsultatsiya, ikkinchi fikr — yakka
  /// advokat, ikkinchi fikr — advokatlar guruhi. Darhol ulanadiganlar oldin
  /// (shoshilgan mijoz), 2 ustunda qatorlar shu juftlar.
  static const serviceOrder = [
    UrgentKinds.express,
    UrgentKinds.traffic,
    UrgentKinds.video,
    UrgentKinds.chat,
    UrgentKinds.secondSingle,
    UrgentKinds.secondGroup,
  ];

  /// Sahifadagi xizmatlar: [serviceOrder] bo'yicha, katalogda yo'q xizmat
  /// ko'rsatilmaydi; tartibda yo'q (yangi) tur — oxirida, katalog tartibida.
  static List<UrgentService> servicesOf(UrgentCatalog catalog) => [
    for (final k in serviceOrder) ?catalog.service(k),
    for (final s in catalog.services)
      if (!serviceOrder.contains(s.key)) s,
  ];

  /// Faol so'rovlardan eng muhimi: jonli qo'ng'iroq (kirish mumkin), so'ng
  /// advokat qidirilayotgani, so'ng qolganlari (ro'yxat tartibida). Faol
  /// so'rov yo'q — null.
  static UrgentRequest? topActive(Iterable<UrgentRequest> requests) {
    UrgentRequest? best;
    var bestRank = 3;
    for (final r in requests) {
      if (r.stage != UrgentStage.active) continue;
      final rank = r.canJoinMeeting ? 0 : (r.status == 'open_pool' ? 1 : 2);
      if (rank < bestRank) {
        best = r;
        bestRank = rank;
      }
    }
    return best;
  }

  Future<void> _refresh(BuildContext context, WidgetRef ref) async {
    // Faol so'rovlar jim yangilanadi (xato bo'lsa joriy ro'yxat qoladi).
    unawaited(ref.read(myUrgentRequestsProvider.notifier).reload());
    final had = ref.read(urgentCatalogProvider).hasValue;
    ref.invalidate(urgentCatalogProvider);
    try {
      await ref.read(urgentCatalogProvider.future);
    } catch (e) {
      // Kartalar bor edi — ular qoladi, xato qisqa xabarda; yo'q edi — sahifadagi xato holati.
      if (had && context.mounted) showErrorSnack(context, e);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final catalog = ref.watch(urgentCatalogProvider);
    // Faol so'rovlar — qo'shimcha: yuklanmasa yoki xato bo'lsa ko'rsatilmaydi.
    final requests = ref.watch(myUrgentRequestsProvider).value ?? const <UrgentRequest>[];
    final active = [
      for (final r in requests)
        if (r.stage == UrgentStage.active) r,
    ];
    final top = topActive(active);
    // "Mening so'rovlarim"dan kelingan bo'lsa — unga qaytadi (stek o'smasin).
    void openMine() => openRoute(context, Routes.urgentRequests);

    final cat = catalog.value;
    final Widget services;
    if (cat != null) {
      final items = servicesOf(cat);
      services = items.isEmpty
          ? EmptyView(
              icon: AppIcons.duoBolt,
              message: l.urgentLandingNoServices,
              action: OutlinedButton.icon(
                onPressed: () => ref.invalidate(urgentCatalogProvider),
                icon: const Icon(AppIcons.refresh, size: 18),
                label: Text(l.commonRetry),
              ),
            )
          : UrgentServiceGrid(
              services: items,
              // Har xizmat — o'z ma'lumot sahifasi.
              onOpen: (s) => openRoute(context, Routes.urgentNew(s.key)),
            );
    } else if (catalog.hasError) {
      services = ErrorView(error: catalog.error, onRetry: () => ref.invalidate(urgentCatalogProvider));
    } else {
      services = const UrgentServiceGridSkeleton();
    }

    return Scaffold(
      appBar: AppBar(
        title: _BarTitle(l.urgentTitle),
        actions: [
          _MineButton(count: active.length, onTap: openMine),
          const HelpAction(),
          const SizedBox(width: 4),
        ],
      ),
      body: RefreshIndicator.adaptive(
        onRefresh: () => _refresh(context, ref),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(16, 4, 16, 28 + MediaQuery.paddingOf(context).bottom),
          children: [
            const FadeSlideIn(child: UrgentBanner()),
            // "Faol so'rovlar" qatori 48 pt ("Barchasi" bosish joyi) — oraliq kichikroq.
            SizedBox(height: top != null ? 12 : 22),
            if (top != null) ...[
              _ActiveHeader(
                // Son sarlavhaga yopishadi: qator boshida yolg'iz "· 3" qolmaydi.
                title: '${l.urgentActiveTitle}\u00A0·\u00A0${active.length}',
                action: l.urgentSeeAll,
                onAction: openMine,
              ),
              FadeSlideIn(
                key: ValueKey('urgent-active-in-${top.id}'),
                delay: const Duration(milliseconds: 40),
                child: UrgentCaseCard(
                  key: ValueKey('urgent-active-${top.id}'),
                  request: top,
                  inline: true,
                  footer: UrgentActiveFooter.of(top),
                  // So'rov sahifasidan kelingan bo'lsa — unga qaytadi (stek o'smasin).
                  onTap: top.id.isEmpty ? null : () => openRoute(context, Routes.urgentRequest(top.id)),
                ),
              ),
              const SizedBox(height: 24),
            ],
            SectionHeader(title: l.urgentServicesTitle, padding: const EdgeInsets.only(top: 4, bottom: 14)),
            services,
          ],
        ),
      ),
    );
  }
}

/// AppBar'dagi nom: sig'sa — bir qatorda, AppBar shriftida; sig'masa (tor
/// ekran) — ikki qatorga o'raladi, u ham sig'masa (katta matn) shrift AppBar
/// balandligiga sig'guncha kichrayadi. "…" bilan kesilmaydi, so'z bo'linmaydi
/// (AppBar o'zi nomni bir qatorda kesardi). Matn kattaligi ×1,3 gacha.
class _BarTitle extends StatelessWidget {
  const _BarTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = (theme.appBarTheme.titleTextStyle ?? theme.textTheme.titleLarge!).copyWith(height: 1.2);
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: kToolbarHeight - 8),
        child: DefaultTextStyle.merge(
          softWrap: true,
          overflow: TextOverflow.clip,
          child: FitText(text, style: style, minScale: 0.5, fitHeight: true),
        ),
      ),
    );
  }
}

/// "Faol so'rovlar · 3" va o'ngda "Barchasi ›" (`SectionHeader` ko'rinishida).
/// Sarlavha kesilmaydi va bo'linmaydi: eng uzun bo'lak ("so'rovlar · 3" —
/// bo'linmas) havola yonida sig'guncha shrift kichrayadi (tor ekran, katta
/// matn). Havolaning bosish joyi — kamida 48 pt.
class _ActiveHeader extends StatelessWidget {
  const _ActiveHeader({required this.title, required this.action, required this.onAction});

  final String title;
  final String action;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          Expanded(
            child: FitText(
              title,
              style: theme.textTheme.titleMedium!.copyWith(fontWeight: FontWeight.w700),
              minScale: 0.5,
            ),
          ),
          const SizedBox(width: 8),
          InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: onAction,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(action, style: theme.textTheme.labelLarge?.copyWith(color: cs.primary)),
                    const SizedBox(width: 2),
                    Icon(AppIcons.chevronRight, size: 16, color: cs.primary),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// AppBar'dagi "Mening so'rovlarim": Buyurtmalar tabidagi planshet belgisi va
/// faol so'rovlar soni (ko'k — ogohlantirish emas, son).
class _MineButton extends StatelessWidget {
  const _MineButton({required this.count, required this.onTap});

  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return IconButton(
      tooltip: AppLocalizations.of(context).urgentMine,
      onPressed: onTap,
      icon: Badge(
        isLabelVisible: count > 0,
        backgroundColor: cs.primary,
        textColor: cs.onPrimary,
        label: Text('$count', textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3)),
        child: const Icon(AppIcons.ordersNav),
      ),
    );
  }
}
