// "Tezkor navbatchi advokat" bosh sahifasi — `/c/urgent` (2026-11-21, v3):
//   flutter test test_preview/urgent_landing_preview_test.dart
//   → build/previews/urgent_landing_*.png
//
// Haqiqiy sahifa (`UrgentScreen`) ilova yo'llari bilan (AppBar'da "orqaga"
// bor), haqiqiy shriftlar, soxta ombor: production katalogi va so'rov sahifasi
// testlarining yozuvlari (vaqt qotirilgan — `urgentPageNow`). Tarmoq yo'q.
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_badge.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/urgent_screen.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/widgets/urgent_case_card.dart';

import '../test/features/urgent/urgent_request_fixtures.dart';
import 'fakes/urgent_fakes.dart';
import 'preview_harness.dart';

const _phone = Size(393, 852);

/// iPhone 11 Pro / 12 mini.
const _small = Size(375, 812);

/// iPhone SE (1-avlod).
const _tiny = Size(320, 568);

/// So'rov sahifasi yozuvlari + production katalogi; [failCatalog] — katalog xato.
class _Backend extends FakeUrgentBackend {
  _Backend(List<String> ids, {this.failCatalog = false})
    : super([
        for (final r in urgentPageRows())
          if (ids.contains(r['id'])) r,
      ]);

  final bool failCatalog;

  @override
  Future<dynamic> catalog() async => failCatalog ? throw ApiError(0) : PreviewUrgentApi().catalog();
}

/// Faol so'rovlar: jonli qo'ng'iroq, qidirilmoqda, guruh uchrashuvi; yopilganlar: 3 ta.
const _mine = [
  UrgentPageIds.live,
  UrgentPageIds.searching,
  UrgentPageIds.group,
  UrgentPageIds.done,
  UrgentPageIds.rated,
  UrgentPageIds.cancelled,
];

/// `app_router.dart` dagi kabi: sahifa boshqa sahifa ustida — AppBar'da "orqaga".
GoRouter _router() => GoRouter(
  initialLocation: Routes.urgent,
  routes: [
    GoRoute(
      path: '/c',
      builder: (_, _) => const Scaffold(),
      routes: [GoRoute(path: 'urgent', builder: (_, _) => const UrgentScreen())],
    ),
  ],
);

/// Bitta rasm; [full] — butun sahifa (ro'yxat uzunligi o'lchanib, shu balandlikda qayta chiziladi).
Future<void> _shot(
  WidgetTester tester,
  String name, {
  List<String> ids = _mine,
  bool failCatalog = false,
  Size size = _phone,
  String lang = 'uz',
  double textScale = 1,
  bool dark = false,
  bool full = false,
}) async {
  Future<void> render(Size s) async {
    final router = _router();
    addTearDown(router.dispose);
    await savePreview(
      tester,
      name,
      const SizedBox(),
      router: router,
      overrides: urgentPageOverrides(_Backend(ids, failCatalog: failCatalog)),
      size: s,
      lang: lang,
      textScale: textScale,
      dark: dark,
    );
  }

  await render(size);
  if (full) {
    final pos = tester.state<ScrollableState>(find.byType(Scrollable).first).position;
    var extent = -1.0;
    for (var i = 0; i < 6 && extent != pos.maxScrollExtent; i++) {
      extent = pos.maxScrollExtent;
      pos.jumpTo(extent);
      await tester.pump();
    }
    await _close(tester);
    await render(Size(size.width, size.height + extent));
  }
  await _close(tester);
}

/// Daraxt yopiladi: jonli belgilar va soatlar to'xtaydi.
Future<void> _close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
}

void main() {
  setUpAll(loadPreviewFonts);
  setUp(() {
    // Jonli belgilar aniq bir lahzada, vaqt qotirilgan — har safar bir xil rasm.
    IconBadge.debugPhaseOverride = 0.3;
    // ignore: invalid_use_of_visible_for_testing_member
    UrgentCaseCard.debugClock = () => urgentPageNow;
  });
  tearDown(() {
    IconBadge.debugPhaseOverride = null;
    // ignore: invalid_use_of_visible_for_testing_member
    UrgentCaseCard.debugClock = null;
  });

  testWidgets('bosh sahifa: jonli qo\'ng\'iroq, butun sahifa, yangi mijoz, qidirilmoqda', (tester) async {
    await _shot(tester, 'urgent_landing');
    await _shot(tester, 'urgent_landing_full', full: true);
    await _shot(tester, 'urgent_landing_new', ids: const [UrgentPageIds.rated]);
    await _shot(tester, 'urgent_landing_searching', ids: const [UrgentPageIds.searching, UrgentPageIds.done]);
  });

  testWidgets('bosh sahifa: qorong\'i, 375 pt, katalog xatosi', (tester) async {
    await _shot(tester, 'urgent_landing_dark', dark: true, full: true);
    await _shot(tester, 'urgent_landing_375', size: _small);
    await _shot(tester, 'urgent_landing_error', failCatalog: true);
  });

  // Kirill alohida: yozuv (`Intl.defaultLocale`) test oxirigacha qoladi.
  testWidgets('bosh sahifa: kirill', (tester) async {
    await _shot(tester, 'urgent_landing_cyrl', lang: 'uz_Cyrl', full: true);
  });

  testWidgets('bosh sahifa: 320 pt (ru ×1,3; uz ×2 — bitta ustun)', (tester) async {
    await _shot(tester, 'urgent_landing_320_ru13', size: _tiny, lang: 'ru', textScale: 1.3, full: true);
    await _shot(tester, 'urgent_landing_320_uz2', size: _tiny, textScale: 2, full: true);
  });
}
