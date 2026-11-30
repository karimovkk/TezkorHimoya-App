import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart' show Intl;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/storage/prefs.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';
import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_request.dart';
import 'package:tezkor_himoya_app/features/urgent/logic/my_urgent_requests_controller.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/my_urgent_requests_screen.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/widgets/urgent_case_card.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/widgets/urgent_compact_card.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/widgets/urgent_filter_bar.dart';
import 'package:tezkor_himoya_app/features/urgent/ui/widgets/urgent_skeleton.dart';

import '../../../test_preview/fakes/base_fakes.dart';
import '../../../test_preview/fakes/urgent_list_fakes.dart';
import '../../../test_preview/preview_harness.dart' show loadPreviewFonts, previewLocale;

// "Mening so'rovlarim" (2026-11-20 qayta dizayni) haqiqiy shriftlar bilan:
// 320–430 pt × uz / uz_Cyrl / ru / en (+ yangi lotin) × tizim matni ×1 / ×1,3 / ×2
// — hech narsa "…" bilan kesilmaydi, so'z o'rtasidan bo'linmaydi, toshib
// ketmaydi; bosiladigan joylar ≥ 48 pt. Ma'lumot — xotiradagi soxta ombor
// (8 ta so'rov: jonli qo'ng'iroq, qidirilmoqda, chat, guruh uchrashuvi,
// baholash oynasi, baholangan, bekor qilingan, muddati o'tgan; tarmoq yo'q).

/// Hech qachon kelmaydigan ro'yxat — skelet.
class _Loading extends MyUrgentRequestsController {
  @override
  Future<List<UrgentRequest>> build() => Completer<List<UrgentRequest>>().future;
}

/// `app_router.dart` dagi kabi ota sahifalar bilan — AppBar'da "orqaga" bor (sarlavhaga joy kam).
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

/// Ro'yxat ilova temasi va tilida, [scale] matn kattaligida; [height] — hamma karta qurilsin.
Future<void> _pump(
  WidgetTester tester, {
  required double width,
  required String lang,
  double scale = 1,
  double height = 900,
  bool dark = false,
  List<Override>? data,
  bool settle = true,
}) async {
  tester.view.physicalSize = Size(width * 3, height * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  // Ilovadagidek (app.dart): kirill / yangi lotinda pul va sana ham shu yozuvda.
  final locale = previewLocale(lang);
  if (locale.scriptCode != null) {
    await initializeDateFormatting();
    Intl.defaultLocale = locale.toString();
  } else {
    Intl.defaultLocale = null;
  }
  addTearDown(() => Intl.defaultLocale = null);
  // ignore: invalid_use_of_visible_for_testing_member
  SharedPreferences.setMockInitialValues({'locale': lang});
  FlutterSecureStorage.setMockInitialValues({});
  final prefs = Prefs(await SharedPreferences.getInstance());
  final router = _router();
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        ...basePreviewOverrides(),
        prefsProvider.overrideWithValue(prefs),
        ...(data ?? urgentListPreviewOverrides()),
      ],
      child: MaterialApp.router(
        routerConfig: router,
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: dark ? ThemeMode.dark : ThemeMode.light,
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
      ),
    ),
  );
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }
}

/// Daraxt yopiladi: jonli belgilar va sanoqlar to'xtaydi.
Future<void> _close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
}

/// Hech bir matn kesilmagan ("…" yo'q), so'z o'rtasidan bo'linmagan va hech narsa toshmagan.
void _expectWhole(WidgetTester tester, String where) {
  expect(tester.takeException(), isNull, reason: '$where: layout error (overflow?)');
  for (final e in find.byType(RichText).evaluate()) {
    final p = e.renderObject! as RenderParagraph;
    if (!p.attached || !p.hasSize) continue;
    final text = p.text.toPlainText();
    expect(p.didExceedMaxLines, isFalse, reason: '$where: "$text" is cut');
    expect(text.contains('…'), isFalse, reason: '$where: "$text" has an ellipsis');
    expect(
      p.getMinIntrinsicWidth(double.infinity),
      lessThanOrEqualTo(p.size.width + 0.5),
      reason: '$where: "$text" splits a word',
    );
  }
}

/// Filtr kapsulalari va to'liq enli tugmalar: bosiladigan joy ≥ 48 pt.
void _expectTargets(WidgetTester tester, String where) {
  final pills = find.descendant(of: find.byType(UrgentFilterBar), matching: find.byType(InkWell));
  expect(pills, findsNWidgets(UrgentFilter.values.length), reason: where);
  for (final e in pills.evaluate()) {
    final size = (e.renderObject! as RenderBox).size;
    expect(size.height, greaterThanOrEqualTo(48), reason: '$where: filter pill');
    expect(size.width, greaterThanOrEqualTo(48), reason: '$where: filter pill');
  }
  final buttons = find.descendant(of: find.byType(WideButton), matching: find.byType(FilledButton));
  for (final e in buttons.evaluate()) {
    expect((e.renderObject! as RenderBox).size.height, greaterThanOrEqualTo(48), reason: '$where: button');
  }
  final back = find.byType(BackButton);
  expect(back, findsOneWidget, reason: '$where: the AppBar has its back button (less room for the title)');
}

void main() {
  setUpAll(loadPreviewFonts);

  const widths = [320.0, 375.0, 393.0, 430.0];
  const langs = ['uz', 'uz_Cyrl', 'ru', 'en'];
  const scales = [1.0, 1.3, 2.0];

  for (final width in widths) {
    for (final lang in langs) {
      for (final scale in scales) {
        testWidgets('all requests: nothing cut ($width pt, $lang, text ×$scale)', (tester) async {
          // Hamma karta qurilsin (ish kartalari baland, katta matnda — yanada).
          await _pump(tester, width: width, lang: lang, scale: scale, height: 2200 * scale + 1200);
          expect(find.byType(UrgentCaseCard), findsNWidgets(4), reason: 'every active card is built');
          expect(find.byType(UrgentCompactCard), findsNWidgets(4), reason: 'every closed card is built');
          expect(find.byType(WideButton), findsNWidgets(3), reason: 'join, chat and rate');
          _expectWhole(tester, 'list');
          _expectTargets(tester, 'list');
          await _close(tester);
        });
      }
    }
  }

  // Qolgan holatlar — eng tor va eng keng ekranda, hamma tilda (+ yangi lotin) va matn kattaligida.
  for (final width in [320.0, 430.0]) {
    for (final lang in [...langs, 'uz_Latn']) {
      for (final scale in scales) {
        testWidgets('other states: filters, empty, loading ($width pt, $lang, text ×$scale)', (tester) async {
          final height = 1600 * scale + 800;
          await _pump(tester, width: width, lang: lang, scale: scale, height: height);
          final l = AppLocalizations.of(tester.element(find.byType(MyUrgentRequestsScreen)));
          // "Yakunlangan": faqat ixcham kartalar.
          await tester.tap(find.descendant(of: find.byType(UrgentFilterBar), matching: find.text(l.urgentFilterDone)));
          await tester.pumpAndSettle();
          expect(find.byType(UrgentCompactCard), findsNWidgets(4));
          _expectWhole(tester, 'done filter');
          await _close(tester);

          // "Faol": faqat ish kartalari.
          await _pump(tester, width: width, lang: lang, scale: scale, height: height);
          await tester.tap(
            find.descendant(of: find.byType(UrgentFilterBar), matching: find.text(l.urgentFilterActive)),
          );
          await tester.pumpAndSettle();
          expect(find.byType(UrgentCaseCard), findsNWidgets(4));
          expect(find.byType(UrgentCompactCard), findsNothing);
          _expectWhole(tester, 'active filter');
          await _close(tester);

          // Faqat yopilganlar bo'lsa "Faol" — bo'sh bo'lim (izoh va belgi).
          await _pump(
            tester,
            width: width,
            lang: lang,
            scale: scale,
            height: 900,
            data: urgentListPreviewOverrides(closedOnly: true),
          );
          await tester.tap(
            find.descendant(of: find.byType(UrgentFilterBar), matching: find.text(l.urgentFilterActive)),
          );
          await tester.pumpAndSettle();
          expect(find.text(l.urgentListEmptyTab), findsOneWidget);
          _expectWhole(tester, 'empty tab');
          await _close(tester);

          // So'rovlar yo'q.
          await _pump(
            tester,
            width: width,
            lang: lang,
            scale: scale,
            height: 900,
            data: urgentListPreviewOverrides(empty: true),
          );
          expect(find.text(l.urgentMineEmpty), findsOneWidget);
          _expectWhole(tester, 'empty');
          await _close(tester);

          // Yuklanmoqda (skelet to'lqini to'xtamaydi — bir necha kadr).
          await _pump(
            tester,
            width: width,
            lang: lang,
            scale: scale,
            height: 900,
            data: [...urgentListPreviewOverrides(), myUrgentRequestsProvider.overrideWith(_Loading.new)],
            settle: false,
          );
          expect(find.byType(UrgentSkeleton), findsOneWidget);
          _expectWhole(tester, 'loading');
          await _close(tester);
        });
      }
    }
  }

  testWidgets('dark theme: nothing cut (393 pt ×1, 320 pt ×2)', (tester) async {
    for (final (width, scale) in [(393.0, 1.0), (320.0, 2.0)]) {
      await _pump(tester, width: width, lang: 'uz', scale: scale, height: 2200 * scale + 1200, dark: true);
      expect(find.byType(UrgentCompactCard), findsNWidgets(4));
      _expectWhole(tester, 'dark $width ×$scale');
      await _close(tester);
    }
  });
}
