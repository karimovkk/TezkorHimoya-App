import 'dart:async';
import 'dart:ui' show Tristate;

import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart' show Intl;
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/realtime/user_socket.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/managed_service_tile.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/managed_services_view.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/service_status_selector.dart';

import '../../../../test_preview/fakes/base_fakes.dart' show PreviewUserSocket;
import '../../../../test_preview/preview_harness.dart' show loadPreviewFonts, previewLocale;
import '../../../helpers/app_harness.dart';
import 'cabinet_fake_api.dart';

// Holat tanlagichi — kartaning o'zida (2026-11-24, egasi: "holatlarni
// cardning o'ziga ham chiqarish kerak"): tabletka sirpanishi, yopiq "Faol",
// darhol tanlash va server rad etsa qaytish, haqiqiy shriftlar bilan
// 320–430 pt × uz / uz_Cyrl / ru / en (+ yangi lotin) × ×1 / ×1,3 / ×2.

final _l = lookupAppLocalizations(const Locale('uz'));

const _manage = '/lawyers/me/services/manage';
String _status(String id) => '/lawyers/me/services/$id/status';
String _config(String id) => '/marketplace/me/services/$id/configuration';

/// [setup] — xizmat sozlamalari veb-kabinetda yakunlangan (backend yakuniy qiymatni bergan).
Map<String, dynamic> _svc(String status, {bool setup = true, bool visible = true}) => {
  'id': 's1',
  'title': 'Xizmat s1',
  'status': status,
  'is_active': true,
  'effective_price': setup ? 1 : 0,
  'is_marketplace_visible': visible,
};

Map<String, dynamic> _list(Map<String, dynamic> item) => {
  'profile': {'is_verified': true, 'verification_status': 'approved'},
  'items': [item],
};

Finder _segment(String status) => find.byKey(ValueKey('svc-status-s1-$status'));

ServiceStatusSelector _selector(WidgetTester tester) =>
    tester.widget<ServiceStatusSelector>(find.byType(ServiceStatusSelector));

Future<void> _pumpList(WidgetTester tester, CabinetFakeApi api) async {
  tester.view.physicalSize = const Size(430 * 3, 1600 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    appHarness(
      const Scaffold(body: ManagedServicesView(fallback: SizedBox())),
      overrides: [apiClientProvider.overrideWithValue(api), userSocketProvider.overrideWithValue(PreviewUserSocket())],
    ),
  );
  await tester.pumpAndSettle();
  // 2026-11-28: qatorda holat yozuvi, tanlagich — xizmat oynasida (qator bosiladi).
  expect(find.byType(ServiceStatusSelector), findsNothing);
  await tester.tap(find.byKey(const ValueKey('svc-open-s1')));
  await tester.pumpAndSettle();
  expect(find.byType(ServiceDetailsSheet), findsOneWidget);
}

/// Bitta tanlagich, karta ichidagi enda (ro'yxat 16 + karta 14 chetlari).
Future<void> _pumpSelector(
  WidgetTester tester, {
  required double width,
  String lang = 'uz',
  double scale = 1,
  String value = 'active',
  Set<String> locked = const {},
  bool saving = false,
  bool enabled = true,
  bool reduceMotion = false,
  ValueChanged<String>? onChanged,
  ValueChanged<String>? onLocked,
}) async {
  tester.view.physicalSize = Size(width * 3, 700 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final locale = previewLocale(lang);
  if (locale.scriptCode != null) {
    await initializeDateFormatting();
    Intl.defaultLocale = locale.toString();
  } else {
    Intl.defaultLocale = null;
  }
  addTearDown(() => Intl.defaultLocale = null);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale), disableAnimations: reduceMotion),
        child: child!,
      ),
      home: Scaffold(
        body: Padding(
          padding: const EdgeInsets.fromLTRB(30, 60, 30, 0),
          child: Column(
            children: [
              ServiceStatusSelector(
                value: value,
                locked: locked,
                lockReason: locked.isEmpty ? '' : _l.sellerServicesV3LockRules,
                saving: saving,
                enabled: enabled,
                keyPrefix: 'svc-status-s1',
                onChanged: onChanged ?? (_) {},
                onLocked: onLocked,
              ),
            ],
          ),
        ),
      ),
    ),
  );
  await tester.pump();
}

/// Hech bir matn kesilmagan va so'z o'rtasidan bo'linmagan.
void _expectWhole(WidgetTester tester, String where) {
  expect(tester.takeException(), isNull, reason: '$where: layout error (overflow?)');
  for (final e in find.byType(RichText).evaluate()) {
    final p = e.renderObject! as RenderParagraph;
    if (!p.attached || !p.hasSize) continue;
    final text = p.text.toPlainText();
    expect(p.didExceedMaxLines, isFalse, reason: '$where: "$text" is cut');
    expect(
      p.getMinIntrinsicWidth(double.infinity),
      lessThanOrEqualTo(p.size.width + 0.5),
      reason: '$where: "$text" splits a word',
    );
  }
}

void main() {
  setUpAll(loadPreviewFonts);

  group('the selector', () {
    testWidgets('a tap gives the status; the thumb slides (~240 ms) and then no frames are asked', (tester) async {
      String? picked;
      await _pumpSelector(tester, width: 393, onChanged: (s) => picked = s);
      await tester.tap(_segment('paused'));
      expect(picked, 'paused');
      expect(_selector(tester).value, 'active', reason: 'the parent decides what is shown');

      // Ota-ona tanlovni ko'rsatadi — tabletka sirpanadi.
      Rect thumb() => tester.getRect(
        find.descendant(of: find.byType(ServiceStatusSelector), matching: find.byType(DecoratedBox)).at(1),
      );
      final start = thumb();
      await _pumpSelector(tester, width: 393, value: 'paused');
      await tester.pump(const Duration(milliseconds: 120));
      final middle = thumb();
      expect(middle.left, greaterThan(start.left), reason: 'moving');
      await tester.pump(const Duration(milliseconds: 200));
      final end = thumb();
      expect(end.left, greaterThan(middle.left));
      await tester.pump(const Duration(milliseconds: 100));
      expect(
        end.left,
        tester
            .getRect(find.descendant(of: find.byType(ServiceStatusSelector), matching: find.byType(DecoratedBox)).at(1))
            .left,
      );
      // Tinch: hech bir harakat (ticker) kadr so'ramaydi.
      await tester.pump(const Duration(seconds: 2));
      expect(tester.binding.transientCallbackCount, 0, reason: 'idle: no animation frames');
      // Tanlangan bo'lakni yana bosish — hech narsa.
      picked = null;
      await _pumpSelector(tester, width: 393, value: 'paused', onChanged: (s) => picked = s);
      await tester.tap(_segment('paused'));
      expect(picked, isNull);
    });

    testWidgets('reduce motion: the thumb jumps at once', (tester) async {
      await _pumpSelector(tester, width: 393, reduceMotion: true);
      await _pumpSelector(tester, width: 393, value: 'inactive', reduceMotion: true);
      await tester.pump(const Duration(seconds: 2));
      expect(tester.binding.transientCallbackCount, 0, reason: 'no sliding frames');
      // Tabletka darhol "Nofaol" ustida: o'sha bo'lakda oq yozuv.
      final label = tester.widget<Text>(
        find.descendant(of: _segment('inactive'), matching: find.text(_l.sellerCabinetServiceInactive)),
      );
      expect(label.style?.color, Colors.white);
    });

    testWidgets('a locked status: a lock glyph; the tap goes to the unlock path or only shakes', (tester) async {
      final unlocked = <String>[];
      final picked = <String>[];
      await _pumpSelector(
        tester,
        width: 393,
        value: 'paused',
        locked: {'active'},
        onChanged: picked.add,
        onLocked: unlocked.add,
      );
      expect(
        find.descendant(
          of: _segment('active'),
          matching: find.byWidgetPredicate((w) => w is Image && '${w.image}'.contains('glyphs/lock.png')),
        ),
        findsOneWidget,
      );
      await tester.tap(_segment('active'));
      expect(unlocked, ['active']);
      expect(picked, isEmpty);

      // Yo'li yo'q: faqat chayqaladi (va qaytib joyiga keladi).
      await _pumpSelector(tester, width: 393, value: 'paused', locked: {'active'}, onChanged: picked.add);
      await tester.tap(_segment('active'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      final shaken = tester
          .widgetList<Transform>(
            find.descendant(of: find.byType(ServiceStatusSelector), matching: find.byType(Transform)),
          )
          .first;
      expect(shaken.transform.getTranslation().x, isNot(0));
      await tester.pumpAndSettle();
      expect(picked, isEmpty);
      // Ekran o'quvchi: qulf sababi bo'lak nomida.
      expect(
        tester.getSemantics(_segment('active')).label,
        '${_l.sellerCabinetServiceActive}. ${_l.sellerServicesV3LockRules}',
      );
    });

    testWidgets('saving: a spinner in the thumb, taps are ignored; disabled: nothing', (tester) async {
      final picked = <String>[];
      await _pumpSelector(tester, width: 393, value: 'paused', saving: true, onChanged: picked.add);
      expect(find.descendant(of: _segment('paused'), matching: find.byType(CircularProgressIndicator)), findsOneWidget);
      await tester.tap(_segment('active'), warnIfMissed: false);
      expect(picked, isEmpty);
      await _pumpSelector(tester, width: 393, enabled: false, onChanged: picked.add);
      await tester.tap(_segment('inactive'), warnIfMissed: false);
      expect(picked, isEmpty);
    });

    testWidgets('semantics: a group of three mutually exclusive buttons, the shown one selected', (tester) async {
      final handle = tester.ensureSemantics();
      await _pumpSelector(tester, width: 393, value: 'inactive');
      final node = tester.getSemantics(_segment('inactive'));
      expect(node.flagsCollection.isSelected, Tristate.isTrue);
      expect(node.flagsCollection.isInMutuallyExclusiveGroup, isTrue);
      expect(tester.getSemantics(_segment('active')).flagsCollection.isSelected, Tristate.isFalse);
      handle.dispose();
    });
  });

  // ── Karta: darhol tanlash, saqlash, qaytish, yopiq "Faol" ─────────────────

  group('the card', () {
    testWidgets('optimistic: the pick shows at once with a spinner; saved — the snack and the new status', (
      tester,
    ) async {
      final hold = Completer<Object?>();
      final api = CabinetFakeApi((c) {
        if (c.method == 'GET' && c.path == _manage) return _list(_svc('active'));
        if (c.path == '/marketplace/service-rules') return const {'items': <Object>[]};
        if (c.method == 'PATCH' && c.path == _status('s1')) return hold.future;
        if (c.path == _config('s1')) return const {'enabled': false};
        return null;
      });
      await _pumpList(tester, api);
      await tester.tap(_segment('paused'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(_selector(tester).value, 'paused', reason: 'shown at once');
      expect(_selector(tester).saving, isTrue);
      expect(find.text(_l.sellerServicesV3StatusPausedHint), findsOneWidget);
      // So'rov ketayotganda boshqa bo'lak bosilmaydi.
      await tester.tap(_segment('inactive'));
      await tester.pump();
      expect(api.to(_status('s1')), hasLength(1));

      hold.complete(_svc('paused', visible: false));
      await tester.pumpAndSettle();
      expect(_selector(tester).value, 'paused');
      expect(_selector(tester).saving, isFalse);
      expect(find.text(_l.sellerCabinetStatusSavedPaused), findsOneWidget);
    });

    testWidgets('refused: the thumb goes back and the reason is said', (tester) async {
      final hold = Completer<Object?>();
      final api = CabinetFakeApi((c) {
        if (c.method == 'GET' && c.path == _manage) return _list(_svc('active'));
        if (c.path == '/marketplace/service-rules') return const {'items': <Object>[]};
        if (c.method == 'PATCH' && c.path == _status('s1')) return hold.future;
        return null;
      });
      await _pumpList(tester, api);
      await tester.tap(_segment('inactive'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(_selector(tester).value, 'inactive');

      hold.completeError(ApiError(503, code: 'service_unavailable'));
      await tester.pumpAndSettle();
      expect(_selector(tester).value, 'active', reason: 'rolled back');
      expect(find.text(_l.sellerServicesV3StatusActiveHint), findsOneWidget);
      expect(find.byType(SnackBar), findsOneWidget, reason: 'the error is said');
      expect(find.text(_l.sellerCabinetStatusSavedInactive), findsNothing);
    });

    testWidgets('setup not finished: "Active" locked with a calm reason, no fix — a tap only shakes', (tester) async {
      final api = CabinetFakeApi((c) {
        if (c.method == 'GET' && c.path == _manage) return _list(_svc('inactive', setup: false, visible: false));
        if (c.path == '/marketplace/service-rules') return const {'items': <Object>[]};
        return null;
      });
      await _pumpList(tester, api);
      expect(_selector(tester).locked, {'active'});
      expect(find.text(_l.sellerServicesV3SetupText), findsOneWidget);
      expect(find.byKey(const ValueKey('svc-fix')), findsNothing, reason: 'finished on the web, no fix in the app');
      await tester.tap(_segment('active'));
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsOneWidget, reason: 'only the service sheet — no form opens');
      expect(api.calls.where((c) => c.method != 'GET'), isEmpty);
      expect(_selector(tester).locked, {'active'});
    });
  });

  // ── Joylashuv: haqiqiy shriftlar, hamma til va matn kattaligi ──────────────

  const widths = [320.0, 375.0, 393.0, 430.0];
  const langs = ['uz', 'uz_Cyrl', 'uz_Latn', 'ru', 'en'];
  const scales = [1.0, 1.3, 2.0];
  for (final width in widths) {
    for (final lang in langs) {
      for (final scale in scales) {
        testWidgets('layout: nothing cut, no word split, segments ≥ 48 ($width pt, $lang, text ×$scale)', (
          tester,
        ) async {
          for (final (value, locked, saving) in [
            ('active', const <String>{}, false),
            ('paused', const {'active'}, false),
            ('inactive', const <String>{}, true),
          ]) {
            await _pumpSelector(
              tester,
              width: width,
              lang: lang,
              scale: scale,
              value: value,
              locked: locked,
              saving: saving,
            );
            _expectWhole(tester, '$value ${locked.isEmpty ? '' : 'locked'}');
            for (final s in ['active', 'paused', 'inactive']) {
              final size = tester.getSize(_segment(s));
              expect(size.height, greaterThanOrEqualTo(48), reason: '$s $size');
              expect(size.width, greaterThanOrEqualTo(48), reason: '$s $size');
            }
          }
          await tester.pumpWidget(const SizedBox());
        });
      }
    }
  }
}
