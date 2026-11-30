// Advokat/yurist bosh sahifasi (v3 "A" + 2026-11-21 AI maydoni,
// "Natijalarim") haqiqiy shriftlar bilan: 320–430 pt × uz / uz_Cyrl / ru / en
// × tizim matni ×1 / ×1,3 / ×2 — hech narsa "…" bilan kesilmaydi, so'z
// o'rtasidan bo'linmaydi, toshib ketmaydi; bosiladigan joylar ≥ 48 pt;
// qorong'i tema va "Harakatni kamaytirish". Holatlar: tasdiqlangan advokat
// (AI, yangi buyurtma, ishlar, natijalar), yangi yurist (6 bo'lim, bo'sh
// karta), tasdiqlanmagan advokat (qadamlar va tuzatish sababi; AI va
// natijalarsiz). Tarmoq yo'q.
import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart' show Intl;
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/widgets/ai_ask_field.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_badge.dart';
import 'package:tezkor_himoya_app/core/widgets/service_grid.dart';
import 'package:tezkor_himoya_app/core/widgets/state_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/vertical_steps.dart';
import 'package:tezkor_himoya_app/features/seller/ui/cabinet_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/home/seller_stats_section.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/decision_card.dart';

import '../../../../test_preview/preview_harness.dart' show loadPreviewFonts, previewLocale;
import '../work/work_fakes.dart';
import 'seller_home_fixtures.dart';

/// Bosh sahifa ilova temasi va tilida; [height] — hamma bo'lim qurilsin.
Future<void> _pump(
  WidgetTester tester,
  FakeWorkApi api,
  HomeSession Function() session, {
  required double width,
  required String lang,
  double scale = 1,
  double height = 900,
  bool dark = false,
  bool still = false,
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
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: homeOverrides(api, session),
      child: MaterialApp(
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
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(scale), disableAnimations: still, accessibleNavigation: false),
          child: child!,
        ),
        home: const CabinetScreen(),
      ),
    ),
  );
  // Sanoq har soniyada qayta quriladi — kadrlar qo'lda.
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 120));
  }
}

/// Daraxt yopiladi: sanoq va belgilar taymerlari to'xtaydi.
Future<void> _close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 1));
}

/// Hech bir matn kesilmagan, so'z o'rtasidan bo'linmagan va hech narsa toshmagan.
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

/// Bosiladigan joylar ≥ 48 × 48 pt (Android ko'rsatmasi — ekran o'quvchi tugunlari bo'yicha).
Future<void> _expectTargets(WidgetTester tester, String where) async {
  final handle = tester.ensureSemantics();
  await tester.pump();
  await expectLater(tester, meetsGuideline(androidTapTargetGuideline), reason: where);
  handle.dispose();
}

final _approvedCabinet = homeCabinetJson(
  newOrders: [
    homeCabinetOrder(),
    homeCabinetOrder(id: 'mo-9', workId: 'MP-9', left: const Duration(minutes: 50)),
  ],
);

/// Reyting bor (`GET /marketplace/me/rating`) — "4,8" va yulduzlar.
final _rated = <String, WorkRoute>{
  'GET /marketplace/me/rating': (_, _) => const {'rating_status': 'rated', 'public_rating': 4.8, 'reviews_count': 17},
};
final _approvedOrders = [
  homeWaitingOrder(),
  homeWorkingOrder(),
  homePaidOrder(),
  homeWorkingOrder(id: 'mo-4', workId: 'MP-20261110-0471', due: const Duration(days: 8)),
];

HomeSession Function() _session({String role = 'advokat', bool limited = false, Map<String, dynamic>? cabinet}) =>
    () => HomeSession(homeSessionState(role: role, limited: limited, cabinet: cabinet, lexgoId: 'TH-200342'));

void main() {
  setUpAll(loadPreviewFonts);
  setUp(() => IconBadge.debugPhaseOverride = 0.3);
  tearDown(() => IconBadge.debugPhaseOverride = null);

  const widths = [320.0, 375.0, 393.0, 430.0];
  const langs = ['uz', 'uz_Cyrl', 'ru', 'en'];
  const scales = [1.0, 1.3, 2.0];

  for (final width in widths) {
    for (final lang in langs) {
      for (final scale in scales) {
        testWidgets('nothing cut: approved, new lawyer, limited ($width pt, $lang, text ×$scale)', (tester) async {
          // Tasdiqlangan advokat: AI, bo'limlar, yangi buyurtma, ishlar, natijalar.
          await _pump(
            tester,
            homeApi(orders: _approvedOrders, extra: _rated),
            _session(cabinet: _approvedCabinet),
            width: width,
            lang: lang,
            scale: scale,
            height: 2800 * scale + 700,
          );
          expect(find.byType(AiAskField), findsOneWidget);
          expect(find.byType(DecisionCard), findsOneWidget);
          expect(find.byKey(const ValueKey('seller-home-cases')), findsOneWidget, reason: 'every block is built');
          expect(find.byType(SellerStatsSection), findsOneWidget);
          // "Bo'limlar": 6 karta; oddiy matnda 375 pt dan boshlab 3 ustun (ikki qator).
          final approvedGrid = tester.widget<ServiceGrid>(find.byType(ServiceGrid));
          expect(approvedGrid.items.length, 6);
          if (width >= 375 && scale == 1.0) expect(approvedGrid.columns, 3, reason: '$width pt, $lang');
          _expectWhole(tester, 'approved advocate');
          await _close(tester);

          // Yangi yurist: 6 bo'lim, ish yo'q, natijalar 0 / 0 / Yangi.
          await _pump(
            tester,
            homeApi(),
            _session(
              role: 'yurist',
              cabinet: homeCabinetJson(role: 'yurist'),
            ),
            width: width,
            lang: lang,
            scale: scale,
            height: 2300 * scale + 600,
          );
          final grid = tester.widget<ServiceGrid>(find.byType(ServiceGrid));
          // 2026-11-23 (egasi: "6 ta bo'lim qolsin") — ikki to'liq qator.
          expect(grid.items.length, 6);
          expect(grid.items.length % grid.columns, 0, reason: 'full rows (${grid.columns} columns)');
          _expectWhole(tester, 'new lawyer');
          await _close(tester);

          // Tasdiqlanmagan advokat: tuzatish so'ralgan, sababi (faqat o'zbekcha), qadamlar.
          await _pump(
            tester,
            homeApi(),
            _session(
              limited: true,
              cabinet: homeCabinetJson(
                limited: true,
                limitedReason: "Diplom nusxasi o'qilmaydi — iltimos, aniqroq nusxasini qayta yuklang",
                verification: const {'status': 'changes_requested'},
              ),
            ),
            width: width,
            lang: lang,
            scale: scale,
            height: 1900 * scale + 600,
          );
          expect(find.byType(VerticalSteps), findsOneWidget);
          _expectWhole(tester, 'limited advocate');
          await _close(tester);
        });
      }
    }
  }

  // Yangi lotin alifbosi va hamma qadam bajarilgan karta — eng tor va eng keng ekranda.
  for (final width in [320.0, 430.0]) {
    for (final scale in scales) {
      testWidgets('new Latin + ready-to-submit card: nothing cut ($width pt, text ×$scale)', (tester) async {
        await _pump(
          tester,
          homeApi(orders: _approvedOrders, extra: _rated),
          _session(cabinet: _approvedCabinet),
          width: width,
          lang: 'uz_Latn',
          scale: scale,
          height: 2800 * scale + 700,
        );
        _expectWhole(tester, 'approved advocate (uz_Latn)');
        await _close(tester);

        for (final lang in ['uz', 'ru']) {
          await _pump(
            tester,
            homeApi(progress: homeProgressJson(done: {'profile', 'identity', 'documents', 'services', 'pricing'})),
            _session(role: 'yurist', limited: true),
            width: width,
            lang: lang,
            scale: scale,
            height: 1700 * scale + 600,
          );
          _expectWhole(tester, 'ready to submit ($lang)');
          await _close(tester);
        }
      });
    }
  }

  // Bosiladigan joylar (≥ 48 pt) — tor va oddiy ekranda, oddiy va katta matnda.
  for (final width in [320.0, 393.0]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('tap targets are at least 48 pt ($width pt, text ×$scale)', (tester) async {
        await _pump(
          tester,
          homeApi(orders: _approvedOrders, extra: _rated),
          _session(cabinet: _approvedCabinet),
          width: width,
          lang: 'uz',
          scale: scale,
          height: 2800 * scale + 700,
        );
        await _expectTargets(tester, 'approved advocate');
        await _close(tester);

        await _pump(
          tester,
          homeApi(),
          _session(role: 'yurist'),
          width: width,
          lang: 'ru',
          scale: scale,
          height: 2300 * scale + 600,
        );
        await _expectTargets(tester, 'new lawyer');
        await _close(tester);

        await _pump(
          tester,
          homeApi(),
          _session(limited: true),
          width: width,
          lang: 'uz',
          scale: scale,
          height: 1900 * scale + 600,
        );
        await _expectTargets(tester, 'limited advocate');
        await _close(tester);
      });
    }
  }

  testWidgets('dark theme: draws without errors; the late order is red', (tester) async {
    final late = homeCabinetJson(newOrders: [homeCabinetOrder(left: const Duration(minutes: 4, seconds: 12))]);
    await _pump(
      tester,
      homeApi(
        orders: [
          homeWaitingOrder(left: const Duration(minutes: 4, seconds: 12)),
          homeWorkingOrder(),
        ],
      ),
      _session(cabinet: homeCabinetJson(newOrders: late['new_orders'] as List<Map<String, dynamic>>)),
      width: 393,
      lang: 'uz',
      dark: true,
      height: 3200,
    );
    _expectWhole(tester, 'dark');
    expect(find.byType(AiAskField), findsOneWidget);
    expect(find.byType(SellerStatsSection), findsOneWidget);
    final bar = tester.widget<StateBar>(
      find.descendant(of: find.byType(DecisionCard), matching: find.byType(StateBar)),
    );
    expect(bar.tone, StateBarTone.danger);
    await _close(tester);

    await _pump(tester, homeApi(), _session(limited: true), width: 393, lang: 'ru', dark: true, height: 2000);
    _expectWhole(tester, 'dark limited');
    await _close(tester);
  });

  testWidgets('reduce motion: everything is in place at once (no fade, the track already filled)', (tester) async {
    await _pump(
      tester,
      homeApi(orders: _approvedOrders, extra: _rated),
      _session(cabinet: _approvedCabinet),
      width: 393,
      lang: 'uz',
      height: 3200,
      still: true,
    );
    // Birinchi kadrdan keyin bo'limlar to'liq ko'rinadi (FadeSlideIn — darhol).
    for (final f in tester.widgetList<FadeTransition>(find.byType(FadeTransition))) {
      expect(f.opacity.value, 1.0);
    }
    // Ishlar — oddiy qatorlar (2026-11-28): hammasi birinchi kadrdayoq joyida.
    expect(find.byKey(const ValueKey('seller-home-cases')), findsOneWidget);
    _expectWhole(tester, 'reduce motion');
    await _close(tester);
  });
}
