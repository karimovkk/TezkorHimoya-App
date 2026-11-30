// Saidbek aka (GM) tasklari, mutaxassislar bo'limi (2026-11-23): A2 — "Xizmat haqida"
// oynasidagi ijrochi, B4 — advokat profilidagi raqamlar.
//
//   flutter test test_preview/gm_lawyers_preview_test.dart → build/previews/gm_*.png
//
// iPhone 11 Pro o'lchamida (375 × 812, tepada 44 pt, pastda 34 pt xavfsiz hudud),
// matn ×1 / ×1,3 / ×2, keyin 320 va 430 pt. Ma'lumot — skrinshotlardagi holat:
// advokat, 7 yil, 47 ish, 85 %, 0 ta bajarilgan buyurtma; xizmat pasportida
// ijrochi `multi`.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/lawyers_repository.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/achievements_page.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/market_seller_detail.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/seller_rating.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/service_passport.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/lawyer_detail_screen.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/service_detail_screen.dart';

import 'fakes/base_fakes.dart';
import 'fakes/lawyers_catalog_fakes.dart';
import 'fakes/lawyers_fakes.dart';
import 'preview_harness.dart';

const _lawyerId = 'u-gm';
const _serviceId = 'svc-citizenship';

/// Skrinshotlardagi advokat va xizmat (production'ga so'rov yo'q).
class _GmRepo extends PreviewLawyersRepository {
  _GmRepo({this.executor = const {'executor_type': 'multi'}});

  /// Pasportdagi ijrochi maydonlari.
  final Map<String, dynamic> executor;

  @override
  Future<MarketSellerDetail> seller(String userId) async => MarketSellerDetail.fromJson({
    'user_id': _lawyerId,
    'lawyer_name': 'Javlonbek Ergashev',
    'seller_type': 'advokat',
    'lexgo_verified': true,
    'region': 'tashkent',
    'district': 'Yunusobod tumani',
    'rating_status': 'unrated',
    'rating': 0,
    'reviews_count': 0,
    'experience_years': 7,
    'advocate_active_experience_years': 7,
    'lawyer_experience_years': 3,
    'total_cases': 47,
    'wins_count': 30,
    'partial_wins_count': 10,
    'success_rate': 85,
    'completed_orders': 0,
    'online_now': true,
    'languages': ['uz', 'ru'],
    'bio': "Jinoyat, fuqarolik va oila huquqi bo'yicha amaliy tajribaga ega advokat.",
    'services': [
      {
        'service_id': _serviceId,
        'title': "O'zbekiston fuqaroligini olish yoki tiklash",
        'delivery_minutes': 14400,
        'category_id': previewCategoryId('pasport_propiska_va_migrasiya'),
        'category_title': 'Паспорт, прописка ва миграция',
        'experience_note': 'Ushbu xizmat 7 yillik amaliy tajriba asosida ko‘rsatiladi.',
      },
    ],
    'reviews': const <Map<String, dynamic>>[],
  });

  /// Hali baholanmagan, yutuqlari yo'q (skrinshotdagidek) — bu bo'limlar ko'rinmaydi.
  @override
  Future<SellerRating> rating(String userId) async => throw ApiError.network();

  @override
  Future<AchievementsPage> achievements(String userId, {int offset = 0, int limit = 20}) async =>
      AchievementsPage.fromJson(const {'items': <Object>[]});

  @override
  Future<ServicePassport?> servicePassport(String serviceId) async => ServicePassport.fromJson({
    'service': {
      'id': _serviceId,
      'description': "Fuqarolikni olish, tiklash yoki fuqaroligi yo'q shaxs maqomidan chiqish uchun hujjatlar va ariza tayyorlash.",
    },
    'passport': {
      'standard_duration': '10',
      'required_documents': ['Pasport yoki ID-karta nusxasi', "Tug'ilganlik haqida guvohnoma"],
      ...executor,
    },
  });
}

List<Override> _overrides(LawyersRepository repo) => [
  ...basePreviewOverrides(),
  lawyersRepositoryProvider.overrideWithValue(repo),
];

/// Ilovadagi yo'llar: mutaxassislar ro'yxati → profil → xizmat sahifasi (`AppBar` da "orqaga").
GoRouter _router(String location) => GoRouter(
  initialLocation: location,
  routes: [
    GoRoute(
      path: '/c/lawyers',
      builder: (_, _) => const Scaffold(),
      routes: [
        GoRoute(
          path: ':id',
          builder: (_, s) => LawyerDetailScreen(lawyerId: s.pathParameters['id']!),
          routes: [
            GoRoute(
              path: 'services/:sid',
              builder: (_, s) =>
                  ServiceDetailScreen(lawyerId: s.pathParameters['id']!, serviceId: s.pathParameters['sid']!),
            ),
          ],
        ),
      ],
    ),
  ],
);

const _profile = '/c/lawyers/$_lawyerId';
const _service = '/c/lawyers/$_lawyerId/services/$_serviceId';

/// iPhone 11 Pro: 375 × 812, tepada 44 pt (notch), pastda 34 pt (home indicator).
Future<void> _open(
  WidgetTester tester,
  String name,
  String location, {
  _GmRepo? repo,
  String lang = 'uz',
  double scale = 1,
  Size size = const Size(375, 812),
}) async {
  tester.view.padding = const FakeViewPadding(top: 44 * 3, bottom: 34 * 3);
  tester.view.viewPadding = const FakeViewPadding(top: 44 * 3, bottom: 34 * 3);
  final router = _router(location);
  addTearDown(router.dispose);
  await savePreview(
    tester,
    name,
    const SizedBox(),
    router: router,
    overrides: _overrides(repo ?? _GmRepo()),
    lang: lang,
    size: size,
    // Butun ilova (pastki oynalar ham) — tizimdagi matn kattaligi kabi.
    textScale: scale,
  );
}

/// Joriy kadr (oyna ochilgan, sahifa surilgan) — `build/previews/<name>.png`.
Future<void> _capture(WidgetTester tester, String name) async {
  for (var i = 0; i < 5; i++) {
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

/// [target] ni ekranning [alignment] qismiga suradi (0 — tepada, 1 — pastda).
Future<void> _reveal(WidgetTester tester, Finder target, {double alignment = 0.5}) async {
  await tester.runAsync(() async {});
  final element = tester.element(target.first);
  // ignore: unawaited_futures
  Scrollable.ensureVisible(element, alignment: alignment);
  for (var i = 0; i < 4; i++) {
    await tester.pump(const Duration(milliseconds: 150));
  }
}

/// A2: xizmat sahifasi → "Xizmat haqida batafsil" oynasi.
Future<void> _aboutSheet(
  WidgetTester tester,
  String name, {
  String lang = 'uz',
  double scale = 1,
  Size? size,
  _GmRepo? repo,
}) async {
  await _open(tester, name, _service, lang: lang, scale: scale, size: size ?? const Size(375, 812), repo: repo);
  final link = find.byKey(const ValueKey('service-about'));
  await _reveal(tester, link, alignment: 0.4);
  await tester.tap(link);
  await _capture(tester, name);
}

void main() {
  setUpAll(loadPreviewFonts);

  // ── A2: "Xizmat haqida" — ijrochi ──────────────────────────────────────────
  testWidgets('a2 uz ×1', (tester) async => _aboutSheet(tester, 'gm_a2'));
  testWidgets('a2 uz ×1.3', (tester) async => _aboutSheet(tester, 'gm_a2_x13', scale: 1.3));
  testWidgets('a2 uz ×2', (tester) async => _aboutSheet(tester, 'gm_a2_x2', scale: 2));
  testWidgets(
    'a2 ru 320',
    (tester) async => _aboutSheet(tester, 'gm_a2_ru_320', lang: 'ru', size: const Size(320, 700)),
  );
  testWidgets(
    'a2 en 430',
    (tester) async => _aboutSheet(tester, 'gm_a2_en_430', lang: 'en', size: const Size(430, 932)),
  );
  testWidgets('a2 uz_Cyrl', (tester) async => _aboutSheet(tester, 'gm_a2_cyrl', lang: 'uz_Cyrl'));
  // Eski yozuv: bitta maydonda vergul bilan ikki tur.
  testWidgets(
    'a2 legacy "advokat,yurist"',
    (tester) async =>
        _aboutSheet(tester, 'gm_a2_legacy_pair', repo: _GmRepo(executor: const {'executor_type': 'advokat,yurist'})),
  );

  // ── B4: profil raqamlari ───────────────────────────────────────────────────
  testWidgets('b4 uz ×1', (tester) async => _open(tester, 'gm_b4', _profile));
  testWidgets('b4 uz ×1.3', (tester) async => _open(tester, 'gm_b4_x13', _profile, scale: 1.3));
  testWidgets('b4 uz ×2', (tester) async => _open(tester, 'gm_b4_x2', _profile, scale: 2, size: const Size(375, 1300)));
  testWidgets(
    'b4 ru 320',
    (tester) async => _open(tester, 'gm_b4_ru_320', _profile, lang: 'ru', size: const Size(320, 760)),
  );
  testWidgets(
    'b4 en 430',
    (tester) async => _open(tester, 'gm_b4_en_430', _profile, lang: 'en', size: const Size(430, 932)),
  );
  testWidgets(
    'b4 uz_Cyrl 320 ×1.3',
    (tester) async =>
        _open(tester, 'gm_b4_cyrl_320_x13', _profile, lang: 'uz_Cyrl', scale: 1.3, size: const Size(320, 900)),
  );
}
