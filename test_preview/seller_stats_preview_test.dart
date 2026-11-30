import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'dart:ui' as ui;
import 'dart:io';
// Advokat/yurist bosh sahifasining eng pastidagi "Natijalarim" (egasi,
// 2026-11-21; namuna `design/references/image copy 49.png`):
//   flutter test test_preview/seller_stats_preview_test.dart
//   → build/previews/seller_stats_*.png
//
// Haqiqiy vidjetlar: SellerStatsSection (3 karta — Mijozlar, Buyurtmalar,
// Reyting; tor joyda — qatorlar), Sparkline. "home" — "Jarayondagi ishlar"
// ostida, haqiqiy provayderlar bilan (soxta API; tarmoq yo'q).
//
// Karta bosilganda ochiladigan "Natijalarim" sahifasi (egasi, 2026-11-21):
//   → build/previews/seller_results_*.png — SellerResultsScreen haqiqiy yo'l
//   bilan ("orqaga" ko'rinadi): Mijozlar, Buyurtmalar, Reyting; bo'sh, xato,
//   yuklanmoqda; qorong'i; uz_Cyrl / ru / en; 320 pt va katta matn.
//   `seller_results_rating_full*` — Reyting butun bo'yi bilan (w3-seller-money):
//   5…1 taqsimot, "Reyting tarkibi" (omillar, ulush, chiziq, jarimalar),
//   "Ko'rsatkichlar" va sharh ostidagi javob; `*_cold` — yangi advokat.
//
// "Profilni tahrirlash" yangi bo'laklari (w3-seller-money; tahrir sahifasining
// o'zi boshqa paketda band — integratsiyadan keyin `seller_cabinet_preview_test`
// da ham chiqadi):
//   → build/previews/seller_profile_edit_*.png — "Profil N% to'ldirilgan",
//   "Shaxsiy ma'lumotlar" (Familiya, Ism, Otasining ismi, Email), pastdagi
//   "Ko'rish" / "Saqlash"; `seller_profile_preview_*` — saqlanmagan
//   o'zgarishlar bilan ommaviy profil ("Ko'rish").
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' show Intl;
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_badge.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/public_profile.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/profile_completeness.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/seller_stats.dart';
import 'package:tezkor_himoya_app/features/seller/ui/seller_public_profile_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/seller_results_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/name_fields.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/page_title.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/profile_completeness.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/home/home_cases.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/home/seller_home_header.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/home/seller_stats_section.dart';

import '../test/features/seller/home/seller_home_fixtures.dart';
import '../test/features/seller/stats/seller_results_fixtures.dart';
import '../test/features/seller/stats/seller_stats_fixtures.dart';
import '../test/features/seller/work/work_fakes.dart';
import 'preview_harness.dart';

/// Bosh sahifadagidek: kulrang fon, 16 pt chetlar, bo'lim sarlavhasi.
class _Page extends StatelessWidget {
  const _Page({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: ListView(padding: const EdgeInsets.fromLTRB(16, 14 - SellerHomeHeader.inset, 16, 24), children: [child]),
    ),
  );
}

Future<void> _shot(
  WidgetTester tester,
  String name,
  AsyncValue<SellerStats> stats, {
  String lang = 'uz',
  bool dark = false,
  double width = 393,
  double height = 300,
  double textScale = 1,
}) async {
  await savePreview(
    tester,
    'seller_stats_$name',
    _Page(
      child: SellerStatsSection(stats: stats, onRetry: () {}),
    ),
    lang: lang,
    dark: dark,
    size: Size(width, height),
    textScale: textScale,
  );
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 1));
}

/// "Jarayondagi ishlar" va ostida "Natijalarim" — haqiqiy provayderlar bilan.
class _HomeTail extends ConsumerWidget {
  const _HomeTail();

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14 - SellerHomeHeader.inset, 16, 24),
        children: [
          const SellerHomeCases(),
          const SizedBox(height: 22 - SellerHomeHeader.inset),
          SellerStatsSection(
            stats: ref.watch(sellerStatsProvider),
            onRetry: ref.read(sellerStatsProvider.notifier).retry,
          ),
        ],
      ),
    ),
  );
}

/// "Natijalarim" sahifasi uchun soxta server: [orders] (null — namuna),
/// reyting, ommaviy profil (sharhlar bilan). [ordersError] — ro'yxat xatosi.
FakeWorkApi _resultsApi({
  List<Map<String, dynamic>>? orders,
  Object? ordersError,
  Map<String, dynamic> rating = resultsRatingJson,
  List<Map<String, dynamic>>? reviews,
}) => homeApi(
  orders: orders ?? resultsSampleOrders(DateTime.now()),
  ordersError: ordersError,
  extra: {
    'GET /marketplace/me/rating': (_, _) => rating,
    'GET /marketplace/lawyers/u-advocate': (_, _) => resultsPublicProfile(reviews: reviews),
    'GET /marketplace/lawyers/u-advocate/services': (_, _) => const {'items': <Object>[]},
  },
);

/// Sahifa haqiqiy yo'l bilan: `/s` ustida `/s/results?tab=` ("orqaga" ko'rinadi).
Future<void> _results(
  WidgetTester tester,
  String name, {
  String tab = 'clients',
  FakeWorkApi? api,
  String lang = 'uz',
  bool dark = false,
  double width = 393,
  double height = 852,
  double textScale = 1,
  Duration settle = const Duration(seconds: 2),
  Future<void> Function()? after,
}) async {
  final router = GoRouter(
    initialLocation: Routes.sellerResultsAt(tab),
    routes: [
      GoRoute(
        path: '/s',
        builder: (_, _) => const Scaffold(),
        routes: [
          GoRoute(
            path: 'results',
            builder: (_, s) => SellerResultsScreen(tab: s.uri.queryParameters['tab'] ?? ''),
          ),
        ],
      ),
    ],
  );
  await savePreview(
    tester,
    'seller_results_$name',
    const SizedBox(),
    router: router,
    overrides: homeOverrides(api ?? _resultsApi(), () => HomeSession(homeSessionState())),
    lang: lang,
    dark: dark,
    size: Size(width, height),
    textScale: textScale,
    settle: settle,
  );
  if (after != null) await after();
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 1));
  // Kirill ko'rinishidan keyin keyingisi lotinda qolsin (savePreview faqat test oxirida tiklaydi).
  Intl.defaultLocale = null;
}

void main() {
  setUpAll(loadPreviewFonts);
  setUp(() => IconBadge.debugPhaseOverride = 0.3);
  tearDown(() => IconBadge.debugPhaseOverride = null);

  testWidgets('ma\'lumot: uz / dark / uz_Cyrl / ru / en', (tester) async {
    await _shot(tester, 'data', const AsyncData(statsSample));
    await _shot(tester, 'dark', const AsyncData(statsSample), dark: true);
    await _shot(tester, 'uz_Cyrl', const AsyncData(statsSample), lang: 'uz_Cyrl');
    await _shot(tester, 'uz_Latn', const AsyncData(statsSample), lang: 'uz_Latn');
    await _shot(tester, 'ru', const AsyncData(statsSample), lang: 'ru');
    await _shot(tester, 'en', const AsyncData(statsSample), lang: 'en');
    await _shot(
      tester,
      'capped',
      const AsyncData(
        SellerStats(
          clients: SellerStatsCount(value: 412, series: [300, 318, 330, 352, 370, 388, 401, 412], recent: 112),
          orders: SellerStatsCount(value: 1250, series: [31, 28, 40, 36, 44, 39, 47, 52], recent: 317),
          rating: SellerStatsRating.rated(4.5, reviews: 380),
          capped: true,
        ),
      ),
    );
  });

  testWidgets('holatlar: bo\'sh, yuklanmoqda, xato, reyting o\'qilmadi', (tester) async {
    await _shot(tester, 'empty', const AsyncData(SellerStats.empty));
    await _shot(tester, 'empty_dark', const AsyncData(SellerStats.empty), dark: true);
    await _shot(tester, 'loading', const AsyncLoading());
    await _shot(tester, 'error', AsyncError(ApiError(500), StackTrace.empty));
    await _shot(tester, 'rating_unknown', AsyncData(statsSample.copyWith(rating: SellerStatsRating.unknown)));
    await _shot(tester, 'rating_loading', AsyncData(statsSample.copyWith(rating: SellerStatsRating.loading)));
  });

  testWidgets('tor ekran va katta matn', (tester) async {
    await _shot(tester, '320', const AsyncData(statsSample), width: 320);
    await _shot(tester, '320_uz_Cyrl_x13', const AsyncData(statsSample), width: 320, lang: 'uz_Cyrl', textScale: 1.3);
    await _shot(tester, '375_ru_x13', const AsyncData(statsSample), width: 375, lang: 'ru', textScale: 1.3);
    await _shot(tester, '393_x2', const AsyncData(statsSample), textScale: 2, height: 560);
    await _shot(tester, '320_ru_x2', const AsyncData(statsSample), width: 320, lang: 'ru', textScale: 2, height: 600);
    await _shot(tester, '430', const AsyncData(statsSample), width: 430);
  });

  testWidgets('bosh sahifada: "Jarayondagi ishlar" ostida (haqiqiy provayderlar)', (tester) async {
    final now = DateTime.now();
    final api = homeApi(
      orders: [homeWorkingOrder(), homePaidOrder(), ...statsSampleOrders(now)],
      extra: {
        'GET /marketplace/me/rating': (_, _) => const {
          'rating_status': 'rated',
          'public_rating': 4.8,
          'reviews_count': 17,
        },
      },
    );
    await savePreview(
      tester,
      'seller_stats_home',
      const _HomeTail(),
      overrides: homeOverrides(api, () => HomeSession(homeSessionState())),
      size: const Size(393, 820),
    );
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('Umumiy: ochilish animatsiyasi kadrlari', (tester) async {
    await _results(
      tester,
      'overview_anim_0',
      tab: 'overview',
      height: 1900,
      settle: const Duration(milliseconds: 4),
      after: () async {
        var n = 1;
        for (final ms in const [120, 200, 300, 500, 1200]) {
          await tester.pump(Duration(milliseconds: ms));
          final boundary = tester.renderObject<RenderRepaintBoundary>(find.byType(RepaintBoundary).first);
          final file = File('build/previews/seller_results_overview_anim_${n++}.png');
          await tester.runAsync(() async {
            final image = await boundary.toImage(pixelRatio: 1.5);
            final data = await image.toByteData(format: ui.ImageByteFormat.png);
            await file.writeAsBytes(data!.buffer.asUint8List());
          });
        }
      },
    );
  });

  testWidgets('sahifa: Umumiy tahlil (uz / dark / ru 320 ×1,3 / en)', (tester) async {
    await _results(tester, 'overview', tab: 'overview', height: 1900);
    await _results(tester, 'overview_dark', tab: 'overview', dark: true, height: 1900);
    await _results(tester, 'overview_ru_320', tab: 'overview', lang: 'ru', width: 320, textScale: 1.3, height: 2300);
    await _results(tester, 'overview_en', tab: 'overview', lang: 'en', height: 1900);
  });

  testWidgets('sahifa: Mijozlar, Buyurtmalar, Reyting (uz / dark / uz_Cyrl / ru / en)', (tester) async {
    await _results(tester, 'clients');
    await _results(tester, 'orders', tab: 'orders');
    await _results(tester, 'rating', tab: 'rating');
    await _results(tester, 'clients_dark', dark: true);
    await _results(tester, 'orders_dark', tab: 'orders', dark: true);
    await _results(tester, 'rating_dark', tab: 'rating', dark: true);
    await _results(tester, 'clients_uz_Cyrl', lang: 'uz_Cyrl');
    await _results(tester, 'orders_ru', tab: 'orders', lang: 'ru');
    await _results(tester, 'rating_en', tab: 'rating', lang: 'en');
  });

  testWidgets('sahifa holatlari: bo\'sh, xato, yangi advokat reytingi', (tester) async {
    await _results(tester, 'clients_empty', api: _resultsApi(orders: const []));
    await _results(
      tester,
      'orders_empty',
      tab: 'orders',
      api: _resultsApi(orders: const []),
    );
    await _results(
      tester,
      'rating_new',
      tab: 'rating',
      api: _resultsApi(orders: const [], rating: const {'rating_status': 'unrated'}, reviews: const []),
    );
    await _results(tester, 'error', api: _resultsApi(ordersError: ApiError(500)));
  });

  testWidgets('sahifa: tor ekran va katta matn', (tester) async {
    await _results(tester, 'clients_320', width: 320, height: 700);
    await _results(tester, 'orders_320_ru_x13', tab: 'orders', width: 320, height: 700, lang: 'ru', textScale: 1.3);
    await _results(
      tester,
      'rating_320_uz_Cyrl_x2',
      tab: 'rating',
      width: 320,
      height: 900,
      lang: 'uz_Cyrl',
      textScale: 2,
    );
    await _results(tester, 'clients_430_x2', width: 430, height: 932, textScale: 2);
  });

  testWidgets('Reyting butun bo\'yi bilan: taqsimot, tarkib, ko\'rsatkichlar, javob', (tester) async {
    await _results(tester, 'rating_full', tab: 'rating', height: 2500);
    await _results(tester, 'rating_full_dark', tab: 'rating', height: 2500, dark: true);
    await _results(tester, 'rating_full_ru', tab: 'rating', height: 2600, lang: 'ru');
    await _results(tester, 'rating_full_en', tab: 'rating', height: 2500, lang: 'en');
    await _results(
      tester,
      'rating_full_320_cyrl_x13',
      tab: 'rating',
      width: 320,
      height: 3400,
      lang: 'uz_Cyrl',
      textScale: 1.3,
    );
    await _results(tester, 'rating_full_320_ru_x2', tab: 'rating', width: 320, height: 5200, lang: 'ru', textScale: 2);
    await _results(
      tester,
      'rating_full_cold',
      tab: 'rating',
      height: 2200,
      api: _resultsApi(
        rating: {
          ...resultsRatingJson,
          'rating_status': 'unrated',
          'weights': {...resultsRatingJson['weights']! as Map, 'cold_start_replaces_client_reviews': true},
          'penalties': const {'substantiated_complaints': 0, 'refunds': 0},
        },
        reviews: const [],
      ),
    );
  });

  testWidgets('Profilni tahrirlash: to\'liqlik, shaxsiy ma\'lumotlar, "Ko\'rish" / "Saqlash"', (tester) async {
    Future<void> edit(
      String name, {
      String lang = 'uz',
      bool dark = false,
      double width = 393,
      double scale = 1,
    }) async {
      await savePreview(
        tester,
        'seller_profile_edit_$name',
        const _EditPieces(),
        lang: lang,
        dark: dark,
        size: Size(width, scale > 1.5 ? 1900 : (scale > 1 ? 1250 : 1000)),
        textScale: scale,
      );
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
      Intl.defaultLocale = null;
    }

    await edit('pieces');
    await edit('pieces_dark', dark: true);
    await edit('pieces_cyrl', lang: 'uz_Cyrl');
    await edit('pieces_ru', lang: 'ru');
    await edit('pieces_en', lang: 'en');
    await edit('pieces_320_ru_x13', lang: 'ru', width: 320, scale: 1.3);
    await edit('pieces_320_x2', width: 320, scale: 2);
  });

  testWidgets('"Ko\'rish": saqlanmagan o\'zgarishlar bilan ommaviy profil', (tester) async {
    Future<void> draft(
      String name, {
      String lang = 'uz',
      bool dark = false,
      double width = 393,
      double scale = 1,
    }) async {
      await savePreview(
        tester,
        'seller_profile_preview_$name',
        const SellerPublicProfileScreen(draft: _draft),
        overrides: homeOverrides(_resultsApi(), () => HomeSession(homeSessionState())),
        lang: lang,
        dark: dark,
        size: Size(width, scale > 1 ? 1900 : 1400),
        textScale: scale,
      );
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
      Intl.defaultLocale = null;
    }

    await draft('draft');
    await draft('draft_dark', dark: true);
    await draft('draft_ru', lang: 'ru');
    await draft('draft_320_cyrl_x13', lang: 'uz_Cyrl', width: 320, scale: 1.3);
  });
}

/// Tahrirdagi saqlanmagan qiymatlar ("Ko'rish" shularni ko'rsatadi).
const _draft = PublicProfileDraft(
  name: 'Dilnoza Rahimova Akmalovna',
  advocate: true,
  avatarUrl: '',
  region: 'tashkent',
  district: 'Yunusobod',
  specializations: ['family-divorce', 'family-alimony', 'labor-dismissal-dispute'],
  languages: ['uz', 'ru'],
  bio: "Oilaviy va mehnat nizolari bo'yicha 12 yillik tajriba. Sudgacha kelishuv va sudda vakillik.",
  experienceYears: 12,
  totalCases: 140,
  barAssociation: "Toshkent shahar advokatlar hay'ati",
  organizationName: '«Adolat» advokatlik byurosi',
);

/// "Profilni tahrirlash" tepasi (integratsiyadagi tartibda): to'liqlik qatori,
/// "Shaxsiy ma'lumotlar" va pastki amallar. Haqiqiy vidjetlar; sahifaning
/// qolgan guruhlari (rasm, asosiy, yo'nalishlar …) bu ko'rinishda yo'q.
class _EditPieces extends StatefulWidget {
  const _EditPieces();

  @override
  State<_EditPieces> createState() => _EditPiecesState();
}

class _EditPiecesState extends State<_EditPieces> {
  final _draft = SellerIdentityDraft(name: 'Dilnoza Rahimova', email: '');
  final _anchors = ProfileFieldAnchors();

  @override
  void dispose() {
    _draft.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final report = ProfileCompleteness.of(
      advocate: true,
      photo: '',
      email: _draft.emailValue,
      region: 'tashkent',
      languages: const ['uz', 'ru'],
      licenseStatus: 'pending_review',
      areas: const ['family-divorce'],
      bio: '',
    );
    return Scaffold(
      appBar: AppBar(title: PageTitle(l.profileEditTitle)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          ProfileCompletenessBar(report: report, anchors: _anchors),
          const SizedBox(height: 22),
          SellerIdentityGroup(draft: _draft, emailKey: _anchors.of(ProfileItem.email)),
        ],
      ),
    );
  }
}
