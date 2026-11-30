// Xizmat sahifasi ko'rinishi (2026-11-19, namuna `design/references/image copy 38.png`):
//   flutter test test_preview/service_detail_preview_test.dart → build/previews/service_detail_*.png
//
// Sahifa ilovadagidek — Xizmatlar ro'yxati ustida ochiladi (`AppBar` da "orqaga" bor).
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/lawyers_repository.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/catalog_service.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/market_seller_detail.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/market_service.dart';
import 'package:tezkor_himoya_app/features/lawyers/logic/category_catalog_provider.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/service_detail_screen.dart';

import 'fakes/base_fakes.dart';
import 'fakes/lawyers_catalog_fakes.dart';
import 'fakes/lawyers_fakes.dart';
import 'preview_harness.dart';

/// Asosiy holat va soxta repozitoriy.
List<Override> _overrides([LawyersRepository? repo, Map<String, CatalogService> catalog = const {}]) => [
  ...basePreviewOverrides(),
  lawyersRepositoryProvider.overrideWithValue(repo ?? PreviewLawyersRepository()),
  if (catalog.isNotEmpty) catalogServicesIndexProvider.overrideWith(() => _CatalogIndex(catalog)),
];

/// Kategoriya sahifasida o'qilgan katalog (xizmat sahifasi undan oladi).
class _CatalogIndex extends CatalogServicesIndex {
  _CatalogIndex(this.initial);

  final Map<String, CatalogService> initial;

  @override
  Map<String, CatalogService> build() => initial;
}

/// Hech bir mutaxassis taklif qilmagan katalog xizmati ("Uy-joy" katalogi,
/// [previewCatalogJson]): mutaxassisni Tezkor Himoya tanlaydi.
final _catalogOnly = CatalogService.listFromJson(previewCatalogJson(previewCategoryId('uy_joy_va_kochmas_mulk'))).first;

/// Mutaxassis (Dilnoza Rahimova) xizmati va mutaxassis tanlanmagan xizmat sahifalari.
final _lawyer = Routes.lawyerService(lawyersPreviewLawyerId, lawyersPreviewServiceId);
final _auto = Routes.serviceDetail(lawyersPreviewAutoServiceId);

/// Ilovadagi yo'llar (sahifa ro'yxat ustida — `AppBar` da "orqaga"). Ostidagi
/// ro'yxat va profil — bo'sh sahifa. [scale] — matn ×.
GoRouter _router(String location, double scale) {
  Widget scaled(Widget child) => scale == 1
      ? child
      : Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
            child: child,
          ),
        );
  String sid(GoRouterState s) => s.pathParameters['sid']!;
  return GoRouter(
    initialLocation: location,
    routes: [
      GoRoute(
        path: '/c/lawyers',
        builder: (_, _) => const Scaffold(),
        routes: [
          GoRoute(
            path: 'service/:sid',
            builder: (_, s) => scaled(ServiceDetailScreen(lawyerId: '', serviceId: sid(s))),
          ),
          GoRoute(
            path: ':id',
            builder: (_, _) => const Scaffold(),
            routes: [
              GoRoute(
                path: 'services/:sid',
                builder: (_, s) => scaled(ServiceDetailScreen(lawyerId: s.pathParameters['id']!, serviceId: sid(s))),
              ),
            ],
          ),
        ],
      ),
    ],
  );
}

/// [location] dagi sahifani router bilan saqlaydi.
Future<void> _save(
  WidgetTester tester,
  String name,
  String location, {
  LawyersRepository? repo,
  String lang = 'uz',
  bool dark = false,
  double scale = 1,
  Size size = const Size(393, 852),
  Map<String, CatalogService> catalog = const {},
}) async {
  final router = _router(location, scale);
  addTearDown(router.dispose);
  await savePreview(
    tester,
    name,
    const SizedBox(),
    router: router,
    overrides: _overrides(repo, catalog),
    lang: lang,
    dark: dark,
    size: size,
  );
}

/// [savePreview] dan keyin (bosish, surish) joriy holatni saqlaydi.
Future<void> _capture(WidgetTester tester, String name) async {
  for (var i = 0; i < 4; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 60)));
    await tester.pump(const Duration(milliseconds: 300));
  }
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byWidgetPredicate((w) => w is RepaintBoundary && w.key is GlobalKey).first,
  );
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 3);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File('build/previews/$name.png');
    await file.parent.create(recursive: true);
    await file.writeAsBytes(data!.buffer.asUint8List());
  });
}

/// Mutaxassis xizmati o'zgartirilgan (uzun nom) yoki profil xato bilan.
class _EditedRepo extends PreviewLawyersRepository {
  _EditedRepo({this.edit, this.fail = false});

  final MarketService Function(MarketService s)? edit;
  final bool fail;

  @override
  Future<MarketSellerDetail> seller(String userId) async {
    if (fail) throw ApiError.network();
    return super.seller(userId);
  }

  /// Xizmat sahifasi xizmatni shu ro'yxatdan oladi (profil javobidan oldin).
  @override
  Future<List<MarketService>> sellerServices(String userId) async {
    final list = (await super.seller(userId)).seller.services;
    return [for (final s in list) s.id == lawyersPreviewServiceId && edit != null ? edit!(s) : s];
  }
}

MarketService _copy(MarketService s, {String? title}) => MarketService(
  id: s.id,
  title: title ?? s.title,
  categoryId: s.categoryId,
  categoryTitle: s.categoryTitle,
  deliveryMinutes: s.deliveryMinutes,
  experienceNote: s.experienceNote,
  advokatRequired: s.advokatRequired,
);

void main() {
  setUpAll(loadPreviewFonts);

  testWidgets('auto: the page', (tester) async {
    await _save(tester, 'service_detail_auto', _auto);
  });

  testWidgets('auto: full length', (tester) async {
    await _save(tester, 'service_detail_auto_full', _auto, size: const Size(393, 1900));
  });

  testWidgets('auto: documents row open', (tester) async {
    await _save(tester, 'service_detail_auto_open', _auto, size: const Size(393, 1700));
    await tester.tap(find.text('Xizmatni olish uchun kerakli hujjatlar'));
    await _capture(tester, 'service_detail_auto_open');
  });

  testWidgets('about sheet', (tester) async {
    await _save(tester, 'service_detail_about_sheet', _lawyer);
    await tester.tap(find.text('Xizmat haqida batafsil'));
    await _capture(tester, 'service_detail_about_sheet');
  });

  testWidgets('lawyer: the page', (tester) async {
    await _save(tester, 'service_detail_lawyer', _lawyer);
  });

  testWidgets('lawyer: full length', (tester) async {
    await _save(tester, 'service_detail_lawyer_full', _lawyer, size: const Size(393, 2100));
  });

  testWidgets('lawyer dark, documents row open', (tester) async {
    await _save(tester, 'service_detail_lawyer_dark', _lawyer, dark: true);
    await tester.tap(find.text('Xizmatni olish uchun kerakli hujjatlar'));
    await _capture(tester, 'service_detail_lawyer_dark_open');
  });

  testWidgets('lawyer: scrolled to the reviews — the title in the bar', (tester) async {
    await _save(tester, 'service_detail_lawyer_scrolled', _lawyer);
    await tester.drag(find.byType(SingleChildScrollView), const Offset(0, -520));
    await _capture(tester, 'service_detail_lawyer_scrolled');
  });

  testWidgets('lawyer: more reviews — "Details" opens all of them', (tester) async {
    final repo = PreviewLawyersRepository(extraReviews: 3);
    await _save(tester, 'service_detail_reviews_sheet', _lawyer, repo: repo);
    await tester.drag(find.byType(SingleChildScrollView), const Offset(0, -900));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Batafsil'));
    await _capture(tester, 'service_detail_reviews_sheet');
  });

  // Har holat alohida testda: bir test ichida `savePreview` qayta chaqirilsa,
  // ProviderScope saqlanib qoladi (oldingi holat ko'rinardi).
  testWidgets('ru 320 pt', (tester) async {
    await _save(tester, 'service_detail_ru_320', _lawyer, lang: 'ru', size: const Size(320, 760));
  });

  testWidgets('Cyrillic (auto)', (tester) async {
    await _save(tester, 'service_detail_cyrl', _auto, lang: 'uz_Cyrl');
  });

  testWidgets('new Latin', (tester) async {
    await _save(tester, 'service_detail_latn', _lawyer, lang: 'uz_Latn');
  });

  testWidgets('en, text ×2', (tester) async {
    await _save(tester, 'service_detail_en_x2', _lawyer, scale: 2, lang: 'en', size: const Size(393, 1600));
  });

  testWidgets('en 320 pt, auto, text ×1.3', (tester) async {
    await _save(tester, 'service_detail_en_auto_320', _auto, scale: 1.3, lang: 'en', size: const Size(320, 1400));
  });

  testWidgets('uz 320 pt, auto, text ×1.3', (tester) async {
    await _save(tester, 'service_detail_auto_320_x13', _auto, scale: 1.3, size: const Size(320, 1400));
  });

  testWidgets('a long title at 320 pt, text ×1.3', (tester) async {
    final repo = _EditedRepo(
      edit: (s) => _copy(s, title: "Uy buzilishida kompensatsiya bo'yicha maslahat va hujjatlar tahlili"),
    );
    await _save(tester, 'service_detail_long_title', _lawyer, scale: 1.3, repo: repo, size: const Size(320, 900));
  });

  testWidgets('loading', (tester) async {
    await _save(tester, 'service_detail_loading', _lawyer, repo: PreviewLawyersRepository(hangDetail: true));
  });

  testWidgets('error', (tester) async {
    await _save(tester, 'service_detail_error', _lawyer, repo: _EditedRepo(fail: true));
  });

  testWidgets('no passport (404)', (tester) async {
    await _save(tester, 'service_detail_no_passport', _auto, repo: PreviewLawyersRepository(noPassport: true));
  });

  // 2026-11-21 (MOBILE §10): katalogdagi xizmatni hech kim taklif qilmaydi —
  // takliflar bo'limi yo'q (faqat ma'lumot).
  testWidgets('catalog only (no offers)', (tester) async {
    await _save(
      tester,
      'service_detail_catalog_only',
      Routes.serviceDetail(_catalogOnly.id),
      catalog: {_catalogOnly.id: _catalogOnly},
    );
  });

  testWidgets('catalog only, 375×812, ru', (tester) async {
    await _save(
      tester,
      'service_detail_catalog_only_375_ru',
      Routes.serviceDetail(_catalogOnly.id),
      catalog: {_catalogOnly.id: _catalogOnly},
      lang: 'ru',
      size: const Size(375, 812),
    );
  });
}
