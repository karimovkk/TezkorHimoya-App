// Tezkor navbatchi advokat — GM tasklari (2026-11-23: A3, B1, B2, B3) uchun
// OLDIN/KEYIN rasmlari, iPhone 11 Pro o'lchamida (375 × 812 pt, Safe Area
// tepada 44, pastda 34), matn ×1, ×1,3 va ×2:
//   flutter test test_preview/urgent_gm_texts_preview_test.dart --dart-define=GM_PHASE=before|after
//   → build/previews/urgent_gm_<task>_<phase>[_t13|_t2].png
//
// - A3: "Shoshilinch videokonsultatsiya" sahifasi, "Qanday bog'lanadi" ochiq.
// - B1: o'sha sahifa va YTH sahifasi boshidan (nom ostidagi gap va va'da).
// - B2: "Ikkinchi fikr — advokatlar guruhi" sahifasi, "Qanday bog'lanadi" ochiq.
// - B3: "Tezkor navbatchi advokat" bosh sahifasi (banner).
//
// Haqiqiy sahifalar, haqiqiy shriftlar, production katalogi; tarmoq yo'q.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_badge.dart';
import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_kinds.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/urgent_form_screen.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/urgent_screen.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/widgets/urgent_case_card.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/widgets/urgent_connect_capsule.dart';

import '../test/features/urgent/urgent_request_fixtures.dart';
import 'fakes/urgent_fakes.dart';
import 'preview_harness.dart';

/// `before` — o'zgartirishdan oldin, `after` — keyin.
const _phase = String.fromEnvironment('GM_PHASE', defaultValue: 'after');

/// iPhone 11 Pro.
const _iphone11Pro = Size(375, 812);

/// Matn kattaligi va fayl nomi qo'shimchasi.
const _scales = [(1.0, ''), (1.3, '_t13'), (2.0, '_t2')];

/// Xizmat sahifasi: `/c/urgent` › `new?kind=` (AppBar'da "orqaga").
GoRouter _formRouter(String kind) => GoRouter(
  initialLocation: Routes.urgentNew(kind),
  routes: [
    GoRoute(
      path: Routes.urgent,
      builder: (_, _) => const Scaffold(),
      routes: [
        GoRoute(
          path: 'new',
          builder: (_, s) => UrgentFormScreen(serviceKind: s.uri.queryParameters['kind'] ?? ''),
        ),
      ],
    ),
  ],
);

/// Bosh sahifa: `/c` › `urgent` (AppBar'da "orqaga").
GoRouter _landingRouter() => GoRouter(
  initialLocation: Routes.urgent,
  routes: [
    GoRoute(
      path: '/c',
      builder: (_, _) => const Scaffold(),
      routes: [GoRoute(path: 'urgent', builder: (_, _) => const UrgentScreen())],
    ),
  ],
);

/// Faol so'rovsiz mijoz (GM rasmidagidek): katalog va bitta yopilgan so'rov.
class _Backend extends FakeUrgentBackend {
  _Backend()
    : super([
        for (final r in urgentPageRows())
          if (r['id'] == UrgentPageIds.rated) r,
      ]);

  @override
  Future<dynamic> catalog() async => PreviewUrgentApi().catalog();
}

/// Safe Area: tepada 44, pastda 34 pt (iPhone 11 Pro).
void _safeArea(WidgetTester tester) {
  tester.view.padding = const FakeViewPadding(top: 44 * 3, bottom: 34 * 3);
  tester.view.viewPadding = const FakeViewPadding(top: 44 * 3, bottom: 34 * 3);
}

/// "Qanday bog'lanadi" ochiladi va oxirigacha ko'rinadigan qilib suriladi;
/// [top] — keyin sahifa boshiga qaytadi (nom ostidagi gap ham ko'rinsin).
Future<void> _openHow(WidgetTester tester, {bool top = false}) async {
  final l = AppLocalizations.of(tester.element(find.byType(UrgentFormScreen)));
  final title = find.text(l.urgentServiceHow);
  await tester.ensureVisible(title);
  await tester.pump(const Duration(milliseconds: 300));
  await tester.tap(title);
  for (var i = 0; i < 4; i++) {
    await tester.pump(const Duration(milliseconds: 150));
  }
  // Kapsula oxiri ko'rinsin; ekranga sig'masa — boshi.
  final ctx = tester.element(find.byType(UrgentConnectCapsule));
  await Scrollable.ensureVisible(ctx, alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd);
  await tester.pump(const Duration(milliseconds: 100));
  if (!ctx.mounted) return;
  await Scrollable.ensureVisible(ctx, alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtStart);
  await tester.pump(const Duration(milliseconds: 300));
  if (top) {
    tester.state<ScrollableState>(find.byType(Scrollable).first).position.jumpTo(0);
    await tester.pump(const Duration(milliseconds: 300));
  }
}

/// Joriy kadr: `savePreview` qo'ygan tashqi `RepaintBoundary` (GlobalKey bilan).
Future<void> _snap(WidgetTester tester, String name) async {
  for (var i = 0; i < 4; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 60)));
    await tester.pump(const Duration(milliseconds: 250));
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

Future<void> _close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
}

Future<void> _service(
  WidgetTester tester,
  String name,
  String kind, {
  bool top = false,
  String lang = 'uz',
  List<(double, String)> scales = _scales,
}) async {
  for (final (scale, suffix) in scales) {
    final file = 'urgent_gm_${name}_$_phase$suffix${lang == 'uz' ? '' : '_$lang'}';
    _safeArea(tester);
    await savePreview(
      tester,
      file,
      const SizedBox(),
      router: _formRouter(kind),
      overrides: urgentPreviewOverrides(),
      size: _iphone11Pro,
      lang: lang,
      textScale: scale,
    );
    await _openHow(tester, top: top);
    await _snap(tester, file);
    await _close(tester);
  }
}

/// Bosh sahifa (banner) bitta rasmda.
Future<void> _landing(WidgetTester tester, String file, {double scale = 1, String lang = 'uz'}) async {
  final router = _landingRouter();
  addTearDown(router.dispose);
  _safeArea(tester);
  await savePreview(
    tester,
    file,
    const SizedBox(),
    router: router,
    overrides: urgentPageOverrides(_Backend()),
    size: _iphone11Pro,
    lang: lang,
    textScale: scale,
  );
  await _close(tester);
}

void main() {
  setUpAll(loadPreviewFonts);
  setUp(() {
    IconBadge.debugPhaseOverride = 0.3;
    // ignore: invalid_use_of_visible_for_testing_member
    UrgentCaseCard.debugClock = () => urgentPageNow;
  });
  tearDown(() {
    IconBadge.debugPhaseOverride = null;
    // ignore: invalid_use_of_visible_for_testing_member
    UrgentCaseCard.debugClock = null;
  });

  testWidgets('A3: Shoshilinch videokonsultatsiya, "Qanday bog\'lanadi"', (tester) async {
    await _service(tester, 'A3', UrgentKinds.express);
  });

  testWidgets('B1: sahifa boshi (nom ostidagi gap) va va\'da — Shoshilinch va YTH', (tester) async {
    await _service(tester, 'B1', UrgentKinds.express, top: true);
    await _service(tester, 'B1_traffic', UrgentKinds.traffic, top: true);
  });

  testWidgets('B2: Ikkinchi fikr — advokatlar guruhi', (tester) async {
    await _service(tester, 'B2', UrgentKinds.secondGroup);
  });

  testWidgets('B3: bosh sahifa banneri', (tester) async {
    for (final (scale, suffix) in _scales) {
      await _landing(tester, 'urgent_gm_B3_$_phase$suffix', scale: scale);
    }
  });

  // Ruscha va inglizcha matnlar ham birga tuzatilgan (375 pt, ×1).
  for (final lang in ['ru', 'en']) {
    testWidgets('$lang: A3, B1, B2, B3', (tester) async {
      const one = [(1.0, '')];
      await _service(tester, 'A3', UrgentKinds.express, lang: lang, scales: one);
      await _service(tester, 'B1', UrgentKinds.express, top: true, lang: lang, scales: one);
      await _service(tester, 'B2', UrgentKinds.secondGroup, lang: lang, scales: one);
      await _landing(tester, 'urgent_gm_B3_${_phase}_$lang', lang: lang);
    });
  }
}
