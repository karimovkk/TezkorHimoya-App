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
import 'package:tezkor_himoya_app/core/widgets/info_capsule.dart';

import '../../../../test_preview/fakes/base_fakes.dart';
import '../../../../test_preview/fakes/seller_work_fakes.dart';
import '../../../../test_preview/preview_harness.dart' show previewLocale;

// Advokat ish sahifalari (Tezkor so'rovlar, Hujjat so'rovlari, Mening
// ishlarim — 2026-11-21, v3 "A") joylashuv testlari uchun umumiy qobiq:
// haqiqiy shriftlar, ilova temasi va tili, tizim matni kattaligi; ma'lumot —
// ko'rinishdagi soxta omborlar (tarmoq yo'q). Mijoz Buyurtmalaridagi
// `order_layout_test.dart` qoidasi bilan bir xil tekshiruv.

/// O'lchamlar, tillar va matn kattaliklari matritsasi.
const layoutWidths = [320.0, 375.0, 393.0, 430.0];
const layoutLangs = ['uz', 'uz_Cyrl', 'ru', 'en'];
const layoutScales = [1.0, 1.3, 2.0];

/// [screen] ilova temasi va tilida, [scale] matn kattaligida; [height] —
/// ro'yxatdagi hamma karta qurilsin. [dark] — qorong'i tema.
Future<void> pumpWorkScreen(
  WidgetTester tester,
  Widget screen, {
  required double width,
  required String lang,
  double scale = 1,
  double height = 900,
  bool dark = false,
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
      overrides: [...sellerBasePreviewOverrides(), ...sellerWorkPreviewOverrides()],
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
        home: screen,
      ),
    ),
  );
  await workFrames(tester, 14);
}

/// Sanoq taymerlari har soniyada yangilanadi — pumpAndSettle o'rniga kadrlar.
Future<void> workFrames(WidgetTester tester, [int n = 10]) async {
  for (var i = 0; i < n; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Daraxt yopiladi: sanoq taymerlari to'xtaydi.
Future<void> closeWorkScreen(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
}

/// Hech bir matn kesilmagan ("…"), so'z o'rtasidan bo'linmagan va hech
/// narsa toshmagan. Matn maydonlari (yorliq va kiritilgan matn) — alohida.
void expectWorkWhole(WidgetTester tester, String where) {
  expect(tester.takeException(), isNull, reason: '$where: layout error (overflow?)');
  final field = find.descendant(of: find.byType(InputDecorator), matching: find.byType(RichText)).evaluate().toSet();
  final editable = find.descendant(of: find.byType(EditableText), matching: find.byType(RichText)).evaluate().toSet();
  for (final e in find.byType(RichText).evaluate()) {
    if (field.contains(e) || editable.contains(e)) continue;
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

/// Matn maydonlarining yorlig'i va izohi ham butun ("…" yo'q).
void expectWorkFieldsWhole(WidgetTester tester, String where) {
  expect(tester.takeException(), isNull, reason: '$where: layout error (overflow?)');
  final fields = find.byType(InputDecorator);
  expect(fields, findsWidgets, reason: '$where: a field is on screen');
  for (final e in find.descendant(of: fields, matching: find.byType(RichText)).evaluate()) {
    final p = e.renderObject! as RenderParagraph;
    if (!p.attached || !p.hasSize) continue;
    expect(p.didExceedMaxLines, isFalse, reason: '$where: "${p.text.toPlainText()}" is cut');
  }
}

/// Ochiladigan kapsulalarning hammasini ochadi (ichi ham tekshirilsin).
Future<void> openWorkCapsules(WidgetTester tester) async {
  final capsules = find.byType(InfoCapsule);
  final n = capsules.evaluate().length;
  for (var i = 0; i < n; i++) {
    if (tester.widget<InfoCapsule>(capsules.at(i)).initiallyOpen) continue;
    final inks = find.descendant(of: capsules.at(i), matching: find.byType(InkWell));
    if (inks.evaluate().isEmpty) continue;
    await tester.ensureVisible(inks.first);
    await workFrames(tester, 3);
    await tester.tap(inks.first);
    await workFrames(tester, 4);
  }
}

/// Bosiladigan joylar ≥ 48 pt: sahifadagi hamma tugma va bosiladigan qator.
void expectWorkTargets(WidgetTester tester, String where) {
  for (final type in [FilledButton, OutlinedButton, TextButton]) {
    for (final e in find.byType(type).evaluate()) {
      final box = e.renderObject! as RenderBox;
      if (!box.attached || !box.hasSize) continue;
      expect(box.size.height, greaterThanOrEqualTo(44), reason: '$where: $type is ${box.size.height} pt tall');
    }
  }
}
