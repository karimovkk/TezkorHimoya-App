// Joylashuv tekshiruvi (perf audit, 2026-11-21) — host'da, qurilmasiz:
//
//   flutter test integration_test/perf_audit_layout_test.dart -d flutter-tester   (Android menyusi, host)
//   flutter test integration_test/perf_audit_layout_test.dart -d <simulyator>     (iOS shisha menyusi)
//
// To'liq ilovani (haqiqiy router, soxta ma'lumot) turli telefon o'lchamlarida
// haqiqiy shriftlar bilan chizadi va PNG qiladi; Flutter xatolari (masalan,
// RenderFlex overflow) testni to'xtatmaydi — `LAYOUT_ERROR` qatori bilan
// chiqariladi. Host'da (iOS emas) pastki menyu — Android'dagi Material
// `NavigationBar` (iOS 26 shisha menyusi simulyator rasmlarida).
//
// Faqat diagnostika: lib/ ga tegmaydi, tarmoq yo'q (test_preview/fakes).
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart' show RenderRepaintBoundary, debugDisableShadows;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tezkor_himoya_app/app.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/router/app_router.dart';
import 'package:tezkor_himoya_app/core/router/intro_state.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/storage/prefs.dart';

import '../test_preview/fakes/ai_fakes.dart';
import '../test_preview/fakes/base_fakes.dart';
import '../test_preview/fakes/chat_fakes.dart';
import '../test_preview/fakes/documents_fakes.dart';
import '../test_preview/fakes/home_fakes.dart';
import '../test_preview/fakes/lawyers_fakes.dart';
import '../test_preview/fakes/notifications_fakes.dart';
import '../test_preview/fakes/orders_fakes.dart';
import '../test_preview/fakes/profile_fakes.dart';
import '../test_preview/fakes/seller_cabinet_fakes.dart';
import '../test_preview/fakes/seller_work_fakes.dart';
import '../test_preview/fakes/sos_fakes.dart';
import '../test_preview/fakes/urgent_fakes.dart';
import '../test_preview/preview_harness.dart' show loadPreviewFonts;

const _out = String.fromEnvironment(
  'LAYOUT_OUT',
  defaultValue: '/private/tmp/claude-501/-Users-a--Desktop-TezkorHimoyaApp/c4b96943-c0a8-4288-8adf-059bf999f302/scratchpad/perf/layout',
);

class _Device {
  const _Device(this.name, this.size, this.dpr, this.top, this.bottom, this.text);

  final String name;
  final Size size;
  final double dpr;
  final double top;
  final double bottom;
  final double text;
}

const _devices = [
  // iPhone 11 Pro (375×812, chuqurcha) — matn odatiy va "kattaroq" (×1,3).
  _Device('a_375x812', Size(375, 812), 3, 44, 34, 1),
  _Device('b_375x812_t130', Size(375, 812), 3, 44, 34, 1.3),
  // iPhone SE 2/3, 8 (375×667, "Uy" tugmasi).
  _Device('c_375x667', Size(375, 667), 2, 20, 0, 1),
  // Ommabop Android (360×780 dp): 3 tugmali navigatsiya (48 dp) va katta matn + imo-ishora (16 dp).
  _Device('d_360x780', Size(360, 780), 3, 24, 48, 1),
  _Device('e_360x780_t130', Size(360, 780), 3, 24, 16, 1.3),
];

class _IntroDone extends IntroDoneController {
  @override
  bool build() => true;
}

// ignore: avoid_print
void _say(String s) => print(s);

String _where = '';

Future<void> _settle(WidgetTester tester, {int steps = 5}) async {
  for (var i = 0; i < steps; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 80)));
    await tester.pump(const Duration(milliseconds: 350));
  }
}

Future<void> _capture(WidgetTester tester, GlobalKey key, String name) async {
  await _settle(tester);
  final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 2);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File('$_out/$name.png');
    await file.parent.create(recursive: true);
    await file.writeAsBytes(data!.buffer.asUint8List());
  });
}

Future<void> _run(
  WidgetTester tester,
  _Device d,
  List<Override> overrides,
  List<(String, String, bool)> screens,
) async {
  final oldShadows = debugDisableShadows;
  debugDisableShadows = false;
  tester.view.physicalSize = d.size * d.dpr;
  tester.view.devicePixelRatio = d.dpr;
  tester.view.padding = FakeViewPadding(top: d.top * d.dpr, bottom: d.bottom * d.dpr);
  tester.view.viewPadding = FakeViewPadding(top: d.top * d.dpr, bottom: d.bottom * d.dpr);
  tester.platformDispatcher.textScaleFactorTestValue = d.text;
  final old = FlutterError.onError;
  final seen = <String>{};
  FlutterError.onError = (e) {
    var ex = '';
    try {
      ex = e.exceptionAsString().split('\n').first;
    } catch (_) {
      ex = e.exception.runtimeType.toString();
    }
    var at = '';
    try {
      at = e
          .toString()
          .split('\n')
          .where((l) => l.contains('file:///') || l.contains('package:tezkor_himoya_app/'))
          .take(3)
          .map((l) => l.trim())
          .join(' | ');
    } catch (_) {}
    if (seen.add('$_where $ex $at')) _say('LAYOUT_ERROR [${d.name} $_where] $ex :: $at');
  };
  try {
    final key = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: key,
        child: ProviderScope(retry: (_, _) => null, overrides: overrides, child: const TezkorHimoyaApp()),
      ),
    );
    final container = ProviderScope.containerOf(tester.element(find.byType(TezkorHimoyaApp)));
    await _settle(tester);
    for (final (path, name, scroll) in screens) {
      _where = name;
      container.read(routerProvider).go(path);
      await _capture(tester, key, '${d.name}/$name');
      if (scroll) {
        final s = find.byType(Scrollable);
        if (s.evaluate().isNotEmpty) {
          await tester.drag(s.first, const Offset(0, -560), warnIfMissed: false);
          await _capture(tester, key, '${d.name}/${name}_b');
        }
      }
    }
    // Tinch kadrlar: orb va boshqa ticker'lar to'xtamasin deb pumpAndSettle ishlatilmaydi.
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  } finally {
    FlutterError.onError = old;
    debugDisableShadows = oldShadows;
    tester.view.reset();
    tester.platformDispatcher.clearAllTestValues();
  }
}

Future<Prefs> _prefs() async {
  SharedPreferences.setMockInitialValues({});
  return Prefs(await SharedPreferences.getInstance());
}

void main() {
  setUpAll(() async {
    await loadPreviewFonts();
    await initializeDateFormatting();
  });
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  for (final d in _devices) {
    testWidgets('layout mijoz ${d.name}', (tester) async {
      final prefs = await _prefs();
      await _run(
        tester,
        d,
        [
          prefsProvider.overrideWithValue(prefs),
          introDoneProvider.overrideWith(_IntroDone.new),
          ...basePreviewOverrides(),
          ...homePreviewOverrides(),
          ...lawyersPreviewOverrides(),
          ...urgentPreviewOverrides(),
          ...aiPreviewOverrides(),
          ...chatPreviewOverrides(),
          ...ordersPreviewOverrides(),
          ...documentsPreviewOverrides(),
          ...profilePreviewOverrides(),
          ...notificationsPreviewOverrides(),
          ...sosPreviewOverrides(),
        ],
        [
          (Routes.clientHome, '01_home', true),
          (Routes.lawyersFiltered(view: 'areas'), '02_xizmatlar', false),
          (Routes.ai, '03_ai', true),
          (Routes.orders, '04_buyurtmalar', false),
          (Routes.clientProfile, '05_profil', false),
          (Routes.urgent, '06_tezkor', false),
          (Routes.sos, '07_sos', false),
          (Routes.documentTemplate(documentsPreviewTemplateId), '09_shablon', false),
        ],
      );
    });

    testWidgets('layout sotuvchi ${d.name}', (tester) async {
      final prefs = await _prefs();
      await _run(
        tester,
        d,
        [
          prefsProvider.overrideWithValue(prefs),
          introDoneProvider.overrideWith(_IntroDone.new),
          ...sellerBasePreviewOverrides(),
          ...sellerCabinetPreviewOverrides(),
          ...sellerWorkPreviewOverrides(),
          ...chatPreviewOverrides(),
          ...profilePreviewOverrides(),
          ...notificationsPreviewOverrides(),
        ],
        [
          (Routes.cabinet, '20_s_kabinet', true),
          (Routes.sellerRequestsAt(Routes.sectionOrders), '21_s_buyurtmalar', false),
          (Routes.sellerProfile, '23_s_profil', false),
        ],
      );
    });
  }
}
