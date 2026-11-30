// Advokat/yurist bosh sahifasi tanishtiruvi (2026-11-24, egasi: "mijoz
// rolidagi AI instruktori advokat va yurist rollariga ham"): robotli oyna va
// ko'rsatkichlar — haqiqiy qobiq (SellerShell, pastki menyu) bilan, iPhone 11
// Pro o'lchamida (375 × 812, xavfsiz hudud 44 / 34):
//   flutter test test_preview/seller_tour_preview_test.dart
//   → build/previews/seller_tour_*.png
//
// Tarmoq yo'q: hamma so'rov soxta API'dan.
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/widgets/coach_mark.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_badge.dart';
import 'package:tezkor_himoya_app/features/seller/ui/cabinet_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/home/tour/seller_tour_state.dart';
import 'package:tezkor_himoya_app/features/shell/ui/seller_shell.dart';

import '../test/features/seller/home/seller_home_fixtures.dart';
import 'fakes/base_fakes.dart';
import 'preview_harness.dart';

const _phone = Size(375, 812);

class _Blank extends StatelessWidget {
  const _Blank(this.title);

  final String title;

  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: Text(title)));
}

/// Haqiqiy advokat qobig'i (5 bo'lim — pastki menyu tartibida).
GoRouter _router() => GoRouter(
  initialLocation: Routes.cabinet,
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (_, _, shell) => SellerShell(shell: shell),
      branches: [
        StatefulShellBranch(
          routes: [GoRoute(path: Routes.cabinet, builder: (_, _) => const CabinetScreen())],
        ),
        StatefulShellBranch(
          routes: [GoRoute(path: Routes.sellerRequests, builder: (_, _) => const _Blank('1'))],
        ),
        StatefulShellBranch(
          routes: [GoRoute(path: Routes.sellerAi, builder: (_, _) => const _Blank('2'))],
        ),
        StatefulShellBranch(
          routes: [GoRoute(path: Routes.services, builder: (_, _) => const _Blank('3'))],
        ),
        StatefulShellBranch(
          routes: [GoRoute(path: Routes.sellerProfile, builder: (_, _) => const _Blank('4'))],
        ),
      ],
    ),
  ],
);

/// Soxta API (reyting bilan), sessiya va umumiy holat; tanishtiruv yoqilgan.
List<Override> _overrides(HomeSession Function() session) {
  final api = homeApi(
    extra: {
      'GET /marketplace/me/rating': (_, _) => const {
        'rating_status': 'rated',
        'public_rating': 4.8,
        'reviews_count': 17,
      },
    },
  );
  return [
    apiClientProvider.overrideWithValue(api),
    sessionProvider.overrideWith(session),
    for (final o in basePreviewOverrides().skip(1)) o,
    sellerTourEnabledProvider.overrideWithValue(true),
  ];
}

HomeSession Function() _session({String role = 'advokat', bool limited = false}) =>
    () => HomeSession(
      homeSessionState(
        role: role,
        limited: limited,
        cabinet: limited ? null : homeCabinetJson(role: role),
        lexgoId: 'TH-200342',
      ),
    );

/// Bosh sahifa ochiladi, 1,2 s dan keyin robotli oyna; keyin har ko'rsatkich rasmga olinadi.
Future<void> _tour(
  WidgetTester tester,
  String tag, {
  bool limited = false,
  String lang = 'uz',
  bool dark = false,
  Size size = _phone,
  double top = 44,
  double bottom = 34,
  double textScale = 1,
}) async {
  final insets = FakeViewPadding(top: top * 3, bottom: bottom * 3);
  tester.view.padding = insets;
  tester.view.viewPadding = insets;
  await savePreview(
    tester,
    'seller_tour_${tag}_0',
    const SizedBox(),
    router: _router(),
    overrides: _overrides(_session(limited: limited)),
    lang: lang,
    dark: dark,
    size: size,
    textScale: textScale,
  );
  await captureCurrent(tester, 'seller_tour_${tag}_1_sheet', frames: 6);
  final l = AppLocalizations.of(tester.element(find.byType(CabinetScreen)));
  final start = find.text(l.sellerTourStart);
  await tester.ensureVisible(start);
  await tester.tap(start);
  final coach = find.byType(CoachMarkView);
  var n = 2;
  await captureCurrent(tester, 'seller_tour_${tag}_${n}_step', frames: 9);
  while (coach.evaluate().isNotEmpty && n < 9) {
    final shown = tester.widget<CoachMarkView>(coach);
    await tester.tap(find.descendant(of: coach, matching: find.text(shown.action)));
    n++;
    await captureCurrent(tester, 'seller_tour_${tag}_${n}_step', frames: 10);
  }
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  setUpAll(loadPreviewFonts);
  setUp(() => IconBadge.debugPhaseOverride = 0.3);
  tearDown(() => IconBadge.debugPhaseOverride = null);

  testWidgets('tasdiqlangan advokat (375 × 812)', (tester) => _tour(tester, 'advokat'));
  testWidgets('tasdiqlanmagan advokat (375 × 812)', (tester) => _tour(tester, 'limited', limited: true));
  testWidgets('ru, qorong\'i (393 × 852)', (tester) {
    return _tour(tester, 'ru_dark', lang: 'ru', dark: true, size: const Size(393, 852), top: 59);
  });
  testWidgets('uz_Cyrl, 320 × 568, matn ×2', (tester) {
    return _tour(tester, 'cyrl320x2', lang: 'uz_Cyrl', size: const Size(320, 568), top: 20, bottom: 0, textScale: 2);
  });
}
