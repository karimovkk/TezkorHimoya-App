// Tezkor navbatchi advokat — xizmat sahifasi (faqat ma'lumot) va Xizmatlar
// tabidagi 6 ta navbatchi advokat kartasi:
//   flutter test test_preview/urgent_service_preview_test.dart
//   → build/previews/urgent_service_*.png, build/previews/lawyers_duty_cards*.png
//
// Ilovaning haqiqiy sahifasi (`UrgentFormScreen`) haqiqiy yo'llar bilan (orqaga
// tugmasi ko'rinadi); katalog — production javobi (`fakes/urgent_fakes.dart`).
// Tarmoq yo'q, so'rov yuborilmaydi.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_badge.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/lawyers_screen.dart';
import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_kinds.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/urgent_form_screen.dart';

import 'fakes/base_fakes.dart';
import 'fakes/lawyers_fakes.dart';
import 'fakes/urgent_fakes.dart';
import 'preview_harness.dart';

const _phone = Size(393, 852);

/// iPhone 11 Pro.
const _small = Size(375, 812);

/// `/c/urgent` › `new?kind=` — sahifada "orqaga" ko'rinadi.
GoRouter _router(String kind) => GoRouter(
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

AppLocalizations _l(WidgetTester tester) => AppLocalizations.of(tester.element(find.byType(UrgentFormScreen)));

/// Joriy kadr (ochiq oyna bilan): `savePreview` qo'ygan tashqi `RepaintBoundary`.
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

/// Daraxt yopiladi: jonli belgilar to'xtaydi.
Future<void> _close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
}

/// Bitta rasm. [act] — chizilgandan keyin (soha tanlash, matn, kapsulani ochish);
/// [full] — butun sahifa: avval ekran o'lchamida chizilib, sahifa uzunligi
/// o'lchanadi, so'ng shu balandlikda qayta chiziladi va [act] takrorlanadi.
Future<void> _shot(
  WidgetTester tester,
  String name,
  String kind, {
  Size size = _phone,
  String lang = 'uz',
  double textScale = 1,
  bool dark = false,
  bool full = false,
  Future<void> Function(WidgetTester tester)? act,
}) async {
  Future<void> render(Size s) async {
    await savePreview(
      tester,
      name,
      const SizedBox(),
      router: _router(kind),
      overrides: urgentPreviewOverrides(),
      size: s,
      lang: lang,
      dark: dark,
      textScale: textScale,
    );
    if (act != null) await act(tester);
  }

  await render(size);
  if (full) {
    final pos = tester.state<ScrollableState>(find.byType(Scrollable).first).position;
    final extent = pos.maxScrollExtent;
    await _close(tester);
    await render(Size(size.width, size.height + extent));
  }
  if (act != null) await _snap(tester, name);
  await _close(tester);
}

/// Kapsulani ochadi.
Future<void> Function(WidgetTester) _open(String Function(AppLocalizations l) title) => (tester) async {
  await tester.tap(find.text(title(_l(tester))));
  await tester.pump(const Duration(milliseconds: 400));
};

/// Xizmatlar tabi: asosiy holat va soxta repozitoriy.
List<Override> _lawyersOverrides() => [...basePreviewOverrides(), ...lawyersPreviewOverrides()];

void main() {
  setUpAll(loadPreviewFonts);
  // Jonli belgilar (qulf) aniq bir lahzada — har safar bir xil rasm.
  setUp(() => IconBadge.debugPhaseOverride = 0.3);
  tearDown(() => IconBadge.debugPhaseOverride = null);

  testWidgets('xizmat sahifalari: 6 xizmat, kapsulalar', (tester) async {
    await _shot(tester, 'urgent_service_express', UrgentKinds.express);
    await _shot(tester, 'urgent_service_express_terms', UrgentKinds.express, act: _open((l) => l.urgentServiceTerms));
    await _shot(tester, 'urgent_service_traffic', UrgentKinds.traffic, act: _open((l) => l.urgentServiceHow));
    await _shot(tester, 'urgent_service_video', UrgentKinds.video);
    await _shot(tester, 'urgent_service_chat', UrgentKinds.chat, act: _open((l) => l.urgentServiceTerms));
    await _shot(tester, 'urgent_service_single', UrgentKinds.secondSingle);
    await _shot(tester, 'urgent_service_group', UrgentKinds.secondGroup);
    await _shot(tester, 'urgent_service_group_terms', UrgentKinds.secondGroup, act: _open((l) => l.urgentServiceTerms));
  });

  testWidgets('xizmat sahifasi: qorong\'i, 375, 320 ru ×1,3, kirill', (tester) async {
    await _shot(tester, 'urgent_service_express_dark', UrgentKinds.express, dark: true);
    await _shot(tester, 'urgent_service_group_dark', UrgentKinds.secondGroup, dark: true, full: true);
    await _shot(tester, 'urgent_service_express_375', UrgentKinds.express, size: _small);
    await _shot(
      tester,
      'urgent_service_group_320_ru_t13',
      UrgentKinds.secondGroup,
      size: const Size(320, 568),
      lang: 'ru',
      textScale: 1.3,
      full: true,
    );
    await _shot(
      tester,
      'urgent_service_express_320_ru_t13',
      UrgentKinds.express,
      size: const Size(320, 568),
      lang: 'ru',
      textScale: 1.3,
      full: true,
    );
    await _shot(tester, 'urgent_service_single_cyrl', UrgentKinds.secondSingle, lang: 'uz_Cyrl', full: true);
  });

  testWidgets('Xizmatlar tabi: navbatchi advokatning 6 ta kartasi', (tester) async {
    await savePreview(tester, 'lawyers_duty_cards', const LawyersScreen(), overrides: _lawyersOverrides());
    await _close(tester);
    await savePreview(
      tester,
      'lawyers_duty_cards_dark',
      const LawyersScreen(),
      overrides: _lawyersOverrides(),
      dark: true,
    );
    await _close(tester);
    await savePreview(
      tester,
      'lawyers_duty_cards_ru_320',
      const LawyersScreen(),
      overrides: _lawyersOverrides(),
      lang: 'ru',
      size: const Size(320, 900),
    );
    await _close(tester);
    await savePreview(
      tester,
      'lawyers_duty_cards_en_375_t13',
      const LawyersScreen(),
      overrides: _lawyersOverrides(),
      lang: 'en',
      size: const Size(375, 1100),
      textScale: 1.3,
    );
    await _close(tester);
  });
}
