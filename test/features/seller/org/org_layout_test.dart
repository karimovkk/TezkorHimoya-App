import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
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
import 'package:tezkor_himoya_app/features/seller/ui/org/org_add_member_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/org/org_member_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/org/org_workload_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/org/organization_form_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/org/organization_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/org/organizations_screen.dart';

import '../../../../test_preview/fakes/organization_fakes.dart';
import '../../../../test_preview/preview_harness.dart' show loadPreviewFonts, previewLocale;

// "Tashkilot" sahifalari haqiqiy shriftlar bilan: 320–430 pt × uz / uz_Cyrl /
// ru / en × tizim matni ×1 / ×1,3 / ×2 (qorong'i ham) — hech narsa "…" bilan
// kesilmaydi, so'z o'rtasidan bo'linmaydi, toshib ketmaydi; bosiladigan
// joylar ≥ 48 pt. Ma'lumot — xotiradagi soxta API (tarmoq yo'q).

Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  required double width,
  required String lang,
  double scale = 1,
  double height = 900,
  bool dark = false,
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
  await tester.pumpWidget(const SizedBox());
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [...organizationPreviewOverrides(PreviewOrgApi()), prefsProvider.overrideWithValue(prefs)],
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
        builder: (context, c) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
          child: c!,
        ),
        home: child,
      ),
    ),
  );
  await tester.pumpAndSettle();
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

/// Bosiladigan joylar ≥ 48 pt.
void _expectTapTargets(WidgetTester tester, String where) {
  final targets = find.byWidgetPredicate(
    (w) =>
        (w is InkWell && w.onTap != null) ||
        (w is IconButton && w.onPressed != null) ||
        w is Switch ||
        (w is ButtonStyleButton && w.onPressed != null),
  );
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

void main() {
  setUpAll(loadPreviewFonts);

  const widths = [320.0, 375.0, 393.0, 430.0];
  const langs = ['uz', 'uz_Cyrl', 'ru', 'en'];
  const scales = [1.0, 1.3, 2.0];

  final screens = <(String, Widget, double)>[
    ('list', const OrganizationsScreen(), 1100),
    ('dashboard', const OrganizationScreen(orgId: 'org-1'), 3600),
    ('members only', const OrganizationScreen(orgId: 'org-2'), 1400),
    ('workload', const OrgWorkloadScreen(orgId: 'org-1'), 3200),
    ('member', const OrgMemberScreen(orgId: 'org-1', memberId: 'u-1'), 2000),
    ('add member', const OrgAddMemberScreen(orgId: 'org-1'), 1400),
    ('create', const OrganizationFormScreen(), 1400),
  ];

  for (final width in widths) {
    for (final lang in langs) {
      for (final scale in scales) {
        testWidgets('organization pages: nothing cut, targets ≥ 48 ($width pt, $lang, text ×$scale)', (tester) async {
          for (final (name, child, height) in screens) {
            await _pump(tester, child, width: width, lang: lang, scale: scale, height: height * scale);
            _expectWhole(tester, name);
            _expectTapTargets(tester, name);
          }
          await tester.pumpWidget(const SizedBox());
        });
      }
    }
  }

  for (final width in [320.0, 430.0]) {
    for (final lang in langs) {
      testWidgets('organization pages, dark: nothing cut ($width pt, $lang)', (tester) async {
        for (final (name, child, height) in screens) {
          await _pump(tester, child, width: width, lang: lang, scale: 1.3, height: height * 1.3, dark: true);
          _expectWhole(tester, '$name dark');
        }
        await tester.pumpWidget(const SizedBox());
      });
    }
  }
}
