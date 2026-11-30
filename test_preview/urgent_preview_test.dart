// Tezkor advokat — "Mening so'rovlarim" ko'rinishi (2026-11-20 qayta dizayni,
// "Bitta sahifa"; Buyurtmalar bilan bir oila):
//   flutter test test_preview/urgent_preview_test.dart
//   → build/previews/urgent_list*.png
//
// Ish kartalari (faol so'rovlar: jonli qo'ng'iroq, qidirilmoqda, uchrashuv
// belgilangan, chat ochiq) va ixcham kartalar (baholash oynasi, baholangan,
// bekor qilingan, muddati o'tgan); filtr, bo'sh holat va skelet. Tezkor advokat
// sahifasi va so'rov sahifasining ko'rinishlari — o'z fayllarida.
import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_badge.dart';
import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_request.dart';
import 'package:tezkor_himoya_app/features/urgent/logic/my_urgent_requests_controller.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/my_urgent_requests_screen.dart';

import 'fakes/base_fakes.dart';
import 'fakes/urgent_list_fakes.dart';
import 'preview_harness.dart';

const _screen = Size(393, 852);
const _probe = 'urgent_list_probe';

/// `app_router.dart` dagi kabi: ota sahifalar bor — AppBar'da "orqaga" ko'rinadi.
/// Tezkor advokat sahifasi o'rnida bo'sh qobiq (bu fayl faqat ro'yxatni chizadi).
GoRouter _router() => GoRouter(
  initialLocation: Routes.urgentRequests,
  routes: [
    GoRoute(
      path: '/c',
      builder: (_, _) => const Scaffold(),
      routes: [
        GoRoute(
          path: 'urgent',
          builder: (_, _) => const Scaffold(),
          routes: [GoRoute(path: 'requests', builder: (_, _) => const MyUrgentRequestsScreen())],
        ),
      ],
    ),
  ],
);

/// Hech qachon kelmaydigan ro'yxat — skelet ko'rinsin.
class _Loading extends MyUrgentRequestsController {
  @override
  Future<List<UrgentRequest>> build() => Completer<List<UrgentRequest>>().future;
}

/// Daraxt yopiladi: jonli belgilar va sanoqlar to'xtaydi.
Future<void> _close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
}

Future<void> _shot(
  WidgetTester tester,
  String name, {
  Size size = _screen,
  bool dark = false,
  String lang = 'uz',
  double textScale = 1,
  List<Override> data = const [],
  bool keep = false,
}) async {
  final router = _router();
  addTearDown(router.dispose);
  await savePreview(
    tester,
    name,
    const SizedBox(),
    router: router,
    overrides: [...basePreviewOverrides(), ...(data.isEmpty ? urgentListPreviewOverrides() : data)],
    size: size,
    dark: dark,
    lang: lang,
    textScale: textScale,
  );
  if (!keep) await _close(tester);
}

/// Butun ro'yxat: avval ekran o'lchamida chiziladi, ro'yxat uzunligi
/// o'lchanadi, so'ng shu balandlikda qayta chiziladi.
Future<void> _full(
  WidgetTester tester,
  String name, {
  double width = 393,
  bool dark = false,
  String lang = 'uz',
  double textScale = 1,
}) async {
  await _shot(tester, _probe, size: Size(width, 852), dark: dark, lang: lang, textScale: textScale, keep: true);
  // Ro'yxat dangasa quriladi: oxirigacha surib, hamma karta o'lchanguncha takrorlanadi.
  final pos = tester.state<ScrollableState>(find.byType(Scrollable).last).position;
  var last = -1.0;
  for (var i = 0; i < 30 && (pos.maxScrollExtent - last).abs() > 0.5; i++) {
    last = pos.maxScrollExtent;
    pos.jumpTo(pos.maxScrollExtent);
    await tester.pump();
  }
  final extent = pos.maxScrollExtent;
  await _close(tester);
  await _shot(tester, name, size: Size(width, 852 + extent), dark: dark, lang: lang, textScale: textScale);
}

void main() {
  setUpAll(loadPreviewFonts);
  // Jonli lupa aniq bir lahzada — har safar bir xil rasm.
  setUp(() => IconBadge.debugPhaseOverride = 0.3);
  tearDown(() => IconBadge.debugPhaseOverride = null);
  tearDownAll(() {
    final probe = File('build/previews/$_probe.png');
    if (probe.existsSync()) probe.deleteSync();
  });

  testWidgets("Mening so'rovlarim: ro'yxat, butun sahifa va qorong'i tema", (tester) async {
    await _shot(tester, 'urgent_list');
    await _full(tester, 'urgent_list_full');
    await _shot(tester, 'urgent_list_dark', dark: true);
    await _full(tester, 'urgent_list_full_dark', dark: true);
  });

  testWidgets("Mening so'rovlarim: 320 pt (ru ×1,3; kirill ×2) va ruscha", (tester) async {
    await _full(tester, 'urgent_list_320_ru13', width: 320, lang: 'ru', textScale: 1.3);
    await _full(tester, 'urgent_list_320_cyrl20', width: 320, lang: 'uz_Cyrl', textScale: 2);
    await _shot(tester, 'urgent_list_ru', lang: 'ru');
  });

  testWidgets("Mening so'rovlarim: \"Yakunlangan\" filtri", (tester) async {
    await _shot(tester, _probe, keep: true);
    final l = AppLocalizations.of(tester.element(find.byType(MyUrgentRequestsScreen)));
    await tester.tap(find.text(l.urgentFilterDone));
    await captureCurrent(tester, 'urgent_list_done');
    await _close(tester);
  });

  testWidgets("Mening so'rovlarim: bo'sh va yuklanmoqda", (tester) async {
    await _shot(tester, 'urgent_list_empty', data: urgentListPreviewOverrides(empty: true));
    await _shot(tester, 'urgent_list_empty_dark', dark: true, data: urgentListPreviewOverrides(empty: true));
    await _shot(
      tester,
      'urgent_list_loading',
      data: [...urgentListPreviewOverrides(), myUrgentRequestsProvider.overrideWith(_Loading.new)],
    );
  });
}
