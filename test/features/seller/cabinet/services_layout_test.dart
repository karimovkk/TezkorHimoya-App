import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart' show Intl;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/providers.dart';
import 'package:tezkor_himoya_app/core/storage/prefs.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/features/seller/ui/services_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/managed_service_tile.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/rules_gate_row.dart';

import '../../../../test_preview/fakes/seller_services_fakes.dart';
import '../../../../test_preview/preview_harness.dart' show loadPreviewFonts, previewLocale;

// "Xizmatlarim" (2026-11-21) haqiqiy shriftlar bilan: 320–430 pt × uz /
// uz_Cyrl / ru / en (+ yangi lotin) × tizim matni ×1 / ×1,3 / ×2 — hech narsa
// "…" bilan kesilmaydi, so'z o'rtasidan bo'linmaydi, toshib ketmaydi;
// bosiladigan joylar ≥ 48 pt. Qoidalar, tafsilotlar va o'chirish oynalari
// ham. Ma'lumot — xotiradagi soxta API (tarmoq yo'q).

Future<void> _pump(
  WidgetTester tester,
  List<Override> overrides, {
  required double width,
  required String lang,
  double scale = 1,
  double height = 900,
  bool dark = false,
  Widget home = const ServicesScreen(),
}) async {
  tester.view.physicalSize = Size(width * 3, height * 3);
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
  // ignore: invalid_use_of_visible_for_testing_member
  SharedPreferences.setMockInitialValues({'locale': lang});
  FlutterSecureStorage.setMockInitialValues({});
  final prefs = Prefs(await SharedPreferences.getInstance());
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [...overrides, prefsProvider.overrideWithValue(prefs)],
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
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: home,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
}

/// Hech bir matn kesilmagan, so'z o'rtasidan bo'linmagan va hech narsa toshmagan.
void _expectWhole(WidgetTester tester, String where) {
  expect(tester.takeException(), isNull, reason: '$where: layout error (overflow?)');
  final field = find.descendant(of: find.byType(InputDecorator), matching: find.byType(RichText)).evaluate().toSet();
  for (final e in find.byType(RichText).evaluate()) {
    if (field.contains(e)) continue;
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

/// Matn maydonlari (yorliq, yo'riqnoma, izoh, xato) ham "…" bilan kesilmagan.
void _expectFieldsWhole(WidgetTester tester, String where) {
  final fields = find.byType(InputDecorator);
  expect(fields, findsWidgets, reason: '$where: a field is on screen');
  for (final e in find.descendant(of: fields, matching: find.byType(RichText)).evaluate()) {
    final p = e.renderObject! as RenderParagraph;
    if (!p.attached || !p.hasSize) continue;
    expect(p.didExceedMaxLines, isFalse, reason: '$where: "${p.text.toPlainText()}" is cut');
  }
}

/// Bosiladigan joylar (tugma, kalit, "⋮", bosiladigan qator) ≥ 48 pt.
void _expectTapTargets(WidgetTester tester, String where) {
  final targets = find.byWidgetPredicate(
    (w) =>
        (w is InkWell && w.onTap != null) ||
        (w is IconButton && w.onPressed != null) ||
        w is Switch ||
        (w is ButtonStyleButton && w.onPressed != null),
  );
  // Tugma ichidagi InkWell (40 pt ko'rinish) — tugmaning o'zi (bosish joyi 48 pt) tekshiriladi.
  final inButtons = find
      .descendant(
        of: find.byWidgetPredicate((w) => w is IconButton || w is ButtonStyleButton),
        matching: find.byType(InkWell),
      )
      .evaluate()
      .toSet();
  for (final e in targets.evaluate()) {
    if (inButtons.contains(e)) continue;
    final box = e.renderObject;
    if (box is! RenderBox || !box.attached || !box.hasSize) continue;
    final s = box.size;
    expect(s.height, greaterThanOrEqualTo(47.5), reason: '$where: ${e.widget.runtimeType} $s');
    if (e.widget is IconButton || e.widget is Switch) {
      expect(s.width, greaterThanOrEqualTo(47.5), reason: '$where: ${e.widget.runtimeType} $s');
    }
  }
}

Future<void> _tap(WidgetTester tester, Finder f) async {
  // Karta qurilmagan bo'lishi mumkin (ro'yxat surilgan) — avval tepaga, topilmasa pastga.
  if (f.evaluate().isEmpty) {
    final list = find.byType(Scrollable).first;
    try {
      await tester.scrollUntilVisible(f, -300, scrollable: list, maxScrolls: 30);
    } catch (_) {
      await tester.scrollUntilVisible(f, 300, scrollable: list, maxScrolls: 60);
    }
  }
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

Future<void> _dismiss(WidgetTester tester) async {
  await tester.tapAt(const Offset(8, 8));
  await tester.pumpAndSettle();
}

/// Soxta ro'yxatdagi xizmatlar (kalit — `svc-<id>`; nomi tilga qarab o'zgaradi).
const _ids = ['svc-meros', 'svc-rent', 'svc-labour', 'svc-divorce', 'svc-court', 'svc-debt'];

void main() {
  setUpAll(loadPreviewFonts);

  const widths = [320.0, 375.0, 393.0, 430.0];
  const langs = ['uz', 'uz_Cyrl', 'ru', 'en'];
  const scales = [1.0, 1.3, 2.0];

  for (final width in widths) {
    for (final lang in langs) {
      for (final scale in scales) {
        testWidgets('list: nothing cut, targets ≥ 48 ($width pt, $lang, text ×$scale)', (tester) async {
          await _pump(
            tester,
            sellerServicesPreviewOverrides(PreviewSellerServicesApi()),
            width: width,
            lang: lang,
            scale: scale,
            height: 2300 * scale + 1300,
          );
          expect(find.byType(ManagedServiceTile), findsNWidgets(6), reason: 'every card is built');
          _expectWhole(tester, 'list');
          _expectTapTargets(tester, 'list');
          // 2026-11-24: karta bosilsa pastdan tafsilotlar oynasi — holat, qoidalar va o'chirish.
          for (final id in _ids) {
            await _tap(
              tester,
              find.descendant(of: find.byKey(ValueKey('svc-$id')), matching: find.byType(InkWell)).first,
            );
            final sheet = find.byKey(ValueKey('svc-sheet-$id'));
            expect(sheet, findsOneWidget, reason: '$id: the details sheet');
            _expectWhole(tester, 'sheet $id');
            _expectTapTargets(tester, 'sheet $id');
            await _dismiss(tester);
            expect(sheet, findsNothing, reason: '$id: the sheet closes');
          }
          await _close(tester);
        });
      }
    }
  }

  // Oynalar — eng tor va eng keng ekranda, hamma tilda (+ yangi lotin) va matn kattaligida.
  for (final width in [320.0, 430.0]) {
    for (final lang in [...langs, 'uz_Latn']) {
      for (final scale in scales) {
        testWidgets('sheets: rules, details, delete ($width pt, $lang, text ×$scale)', (tester) async {
          final l = lookupAppLocalizations(previewLocale(lang));
          await _pump(
            tester,
            sellerServicesPreviewOverrides(PreviewSellerServicesApi()),
            width: width,
            lang: lang,
            scale: scale,
            height: 1100 * scale + 600,
          );

          // Tuzatishlar kartaning o'zida (2026-11-24) — oyna ochilmaydi.
          await _tap(
            tester,
            find.descendant(
              of: find.byKey(const ValueKey('svc-svc-rent')),
              matching: find.text(l.sellerServicesV3RulesFix),
            ),
          );
          expect(find.text(l.sellerServicesV3RulesSheetTitle), findsOneWidget);
          _expectWhole(tester, 'rules');
          _expectTapTargets(tester, 'rules');
          await _dismiss(tester);

          // Amallar tafsilotlar oynasida ("⋮" yo'q): qizil "O'chirish" — oyna yopilib, tasdiq so'raladi.
          await _tap(
            tester,
            find.descendant(of: find.byKey(const ValueKey('svc-svc-divorce')), matching: find.byType(InkWell)).first,
          );
          final details = find.byKey(const ValueKey('svc-sheet-svc-divorce'));
          expect(details, findsOneWidget);
          _expectWhole(tester, 'actions');
          _expectTapTargets(tester, 'actions');
          await _tap(
            tester,
            find.descendant(of: details, matching: find.widgetWithText(OutlinedButton, l.commonDelete)),
          );
          expect(details, findsNothing);
          expect(find.text(l.sellerCabinetRemoveTitle), findsOneWidget);
          _expectWhole(tester, 'delete');
          _expectTapTargets(tester, 'delete');
          await _tap(tester, find.text(l.commonBack));
          await _close(tester);
        });
      }
    }
  }

  // Holatlar: bo'sh, profil tasdiqlanmagan, qulf (yurist va advokat); qorong'i ham.
  for (final width in [320.0, 430.0]) {
    for (final lang in langs) {
      for (final scale in [1.0, 2.0]) {
        testWidgets('states: nothing cut ($width pt, $lang, text ×$scale)', (tester) async {
          for (final (name, overrides) in [
            ('empty', sellerServicesPreviewOverrides(PreviewSellerServicesApi(kind: PreviewServicesCase.empty))),
            (
              'unverified',
              sellerServicesPreviewOverrides(PreviewSellerServicesApi(kind: PreviewServicesCase.unverified)),
            ),
            (
              'locked yurist',
              sellerServicesPreviewOverrides(PreviewSellerServicesApi(), role: PreviewServicesRole.limitedYurist),
            ),
            (
              'locked',
              sellerServicesPreviewOverrides(PreviewSellerServicesApi(), role: PreviewServicesRole.limitedAdvocate),
            ),
            (
              'paused all',
              sellerServicesPreviewOverrides(PreviewSellerServicesApi(acceptingOrders: false, gateClosed: false)),
            ),
          ]) {
            await _pump(
              tester,
              overrides,
              width: width,
              lang: lang,
              scale: scale,
              height: 1400 * scale + 700,
              dark: name == 'unverified',
            );
            _expectWhole(tester, name);
            _expectTapTargets(tester, name);
            await _close(tester);
          }
        });
      }
    }
  }

  // ── 2026-11-23: darvoza qatori va oynasi, qidiruv ──

  for (final width in widths) {
    for (final lang in langs) {
      for (final scale in scales) {
        testWidgets('the gate row: nothing cut, targets ≥ 48 ($width pt, $lang, text ×$scale)', (tester) async {
          await _pump(
            tester,
            sellerServicesPreviewOverrides(PreviewSellerServicesApi()),
            width: width,
            lang: lang,
            scale: scale,
            height: 600 * scale + 400,
            dark: scale == 1.3,
            home: Scaffold(
              body: ListView(
                padding: const EdgeInsets.fromLTRB(16, 40, 16, 40),
                children: [RulesGateRow(onReview: () {})],
              ),
            ),
          );
          expect(find.byType(RulesGateRow), findsOneWidget);
          _expectWhole(tester, 'gate row');
          _expectTapTargets(tester, 'gate row');
          await _close(tester);
        });
      }
    }
  }

  // Darvoza oynasi va qidiruv — eng tor va eng keng ekranda.
  for (final width in [320.0, 430.0]) {
    for (final lang in [...langs, 'uz_Latn']) {
      for (final scale in scales) {
        testWidgets('gate sheet and the search: nothing cut ($width pt, $lang, text ×$scale)', (tester) async {
          final l = lookupAppLocalizations(previewLocale(lang));
          await _pump(
            tester,
            sellerServicesPreviewOverrides(PreviewSellerServicesApi()),
            width: width,
            lang: lang,
            scale: scale,
            height: 1100 * scale + 600,
          );
          await _tap(tester, find.text(l.sellerServicesCfgGateAction));
          expect(find.text(l.sellerServicesCfgReviewLead), findsOneWidget);
          _expectWhole(tester, 'gate sheet');
          _expectTapTargets(tester, 'gate sheet');
          await _close(tester);

          await _pump(
            tester,
            sellerServicesPreviewOverrides(PreviewSellerServicesApi(kind: PreviewServicesCase.many, gateClosed: false)),
            width: width,
            lang: lang,
            scale: scale,
            height: 1600 * scale + 600,
          );
          expect(find.byType(TextField), findsOneWidget, reason: 'more than eight services — the search');
          await tester.enterText(find.byType(TextField), 'zzzz');
          await tester.pumpAndSettle();
          expect(find.text(l.sellerServicesV3SearchEmpty), findsOneWidget);
          _expectWhole(tester, 'search');
          _expectFieldsWhole(tester, 'search');
          _expectTapTargets(tester, 'search');
          await _close(tester);
        });
      }
    }
  }
}
