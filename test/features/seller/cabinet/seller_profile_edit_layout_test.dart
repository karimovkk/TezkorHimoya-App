// "Profilni tahrirlash" (w3-seller-money integratsiyasidan keyin) haqiqiy
// shriftlar bilan: 320–430 pt × uz / uz_Cyrl / ru / en × matn ×1 / ×1,3 / ×2
// (×2 da qorong'i) — hech narsa "…" bilan kesilmaydi, so'z bo'linmaydi.
// Viloyat (2026-11-21, MOBILE §4): eski qiymat izohi va 422 `region_invalid`
// xatosi ham shu matritsada.
import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tezkor_himoya_app/core/widgets/form_kit/form_kit.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart' show Intl;
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_badge.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/own_lawyer_input.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/own_lawyer_profile.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/own_profile_controller.dart';

import '../../../../test_preview/fakes/seller_profile_fakes.dart';
import '../../../../test_preview/preview_harness.dart' show loadPreviewFonts, previewLocale;

import 'package:tezkor_himoya_app/features/seller/ui/seller_profile_edit_screen.dart';

/// Eski (kalit bo'lmagan) viloyatli profil; saqlash — 422 `region_invalid`.
class _LegacyRegion extends OwnProfileController {
  @override
  Future<OwnLawyerProfile> build() async => OwnLawyerProfile.fromJson({
    'lawyer_name': 'Dilnoza Rahimova',
    'region': 'Moskva',
    'district': 'Yunusobod tumani',
    'languages': ['uz', 'ru'],
    'specializations': ['family-divorce'],
    ownLawyerKeptKeys.single: 400000,
    'bio': "Oilaviy nizolar bo'yicha 12 yillik tajriba.",
  });

  @override
  Future<void> save(OwnLawyerInput input) async => throw ApiError.fromResponse(422, {'code': 'region_invalid'});
}

/// Matnlar: "…" yo'q, kesilmaydi, so'z bo'linmaydi (matn maydonlari ichidagilar — alohida).
void _checkTexts(WidgetTester tester, String where) {
  final field = find.descendant(of: find.byType(InputDecorator), matching: find.byType(RichText)).evaluate().toSet();
  for (final e in find.byType(RichText).evaluate()) {
    if (field.contains(e)) continue;
    final p = e.renderObject! as RenderParagraph;
    if (!p.attached || !p.hasSize) continue;
    final text = p.text.toPlainText();
    expect(text.contains('…'), isFalse, reason: '$where: "$text" has "…"');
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
  setUp(() => IconBadge.debugPhaseOverride = 0.3);
  tearDown(() => IconBadge.debugPhaseOverride = null);

  for (final width in const [320.0, 375.0, 393.0, 430.0]) {
    for (final lang in const ['uz', 'uz_Cyrl', 'ru', 'en']) {
      testWidgets('edit screen whole ($width, $lang)', (tester) async {
        final prefs = await previewPrefs();
        for (final scale in const [1.0, 1.3, 2.0]) {
          final where = '$width/$lang/×$scale';
          tester.view.physicalSize = Size(width * 3, 4200 * 3);
          tester.view.devicePixelRatio = 3;
          final locale = previewLocale(lang);
          await initializeDateFormatting();
          Intl.defaultLocale = locale.scriptCode != null ? locale.toString() : null;
          await tester.pumpWidget(
            ProviderScope(
              retry: (_, _) => null,
              overrides: sellerProfileOverrides(prefs: prefs),
              child: MaterialApp(
                theme: AppTheme.light(),
                darkTheme: AppTheme.dark(),
                themeMode: scale == 2.0 ? ThemeMode.dark : ThemeMode.light,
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
                home: const SellerProfileEditScreen(),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: where);
          // Matn maydonlarining ichki yozuvlari (namuna) — asl testdagidek alohida.
          final field = find
              .descendant(of: find.byType(InputDecorator), matching: find.byType(RichText))
              .evaluate()
              .toSet();
          for (final e in find.byType(RichText).evaluate()) {
            if (field.contains(e)) continue;
            final p = e.renderObject! as RenderParagraph;
            if (!p.attached || !p.hasSize) continue;
            final text = p.text.toPlainText();
            expect(text.contains('…'), isFalse, reason: '$where: "$text" has "…"');
            expect(p.didExceedMaxLines, isFalse, reason: '$where: "$text" is cut');
            expect(
              p.getMinIntrinsicWidth(double.infinity),
              lessThanOrEqualTo(p.size.width + 0.5),
              reason: '$where: "$text" splits a word',
            );
          }
          expect(find.byKey(const ValueKey('profile-completeness')), findsOneWidget, reason: where);
          // "Ko'rish" — formaning oxirida (2026-11-28).
          await tester.scrollUntilVisible(
            find.byKey(const ValueKey('profile-preview')),
            400,
            scrollable: find.byType(Scrollable).first,
          );
          expect(tester.getSize(find.byKey(const ValueKey('profile-preview'))).height, greaterThanOrEqualTo(48));
          await tester.pumpWidget(const SizedBox());
          await tester.pump();
        }
        Intl.defaultLocale = null;
        tester.view.reset();
      });
    }
  }

  for (final width in const [320.0, 375.0, 430.0]) {
    for (final lang in const ['uz', 'uz_Cyrl', 'ru', 'en']) {
      testWidgets('region: the old value note and the 422 error ($width, $lang)', (tester) async {
        final prefs = await previewPrefs();
        for (final scale in const [1.0, 1.3, 2.0]) {
          final where = 'region $width/$lang/×$scale';
          tester.view.physicalSize = Size(width * 3, 4200 * 3);
          tester.view.devicePixelRatio = 3;
          final locale = previewLocale(lang);
          final l = await AppLocalizations.delegate.load(locale);
          await initializeDateFormatting();
          Intl.defaultLocale = locale.scriptCode != null ? locale.toString() : null;
          await tester.pumpWidget(
            ProviderScope(
              retry: (_, _) => null,
              overrides: [
                ...sellerProfileOverrides(prefs: prefs),
                ownProfileProvider.overrideWith(_LegacyRegion.new),
              ],
              child: MaterialApp(
                theme: AppTheme.light(),
                darkTheme: AppTheme.dark(),
                themeMode: scale == 2.0 ? ThemeMode.dark : ThemeMode.light,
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
                home: const SellerProfileEditScreen(),
              ),
            ),
          );
          await tester.pumpAndSettle();
          final row = find.widgetWithText(FormFieldRow, l.sellerCabinetRegion);
          expect(
            find.descendant(of: row, matching: find.text(l.commonErrRegionInvalid)),
            findsOneWidget,
            reason: where,
          );
          _checkTexts(tester, '$where note');

          await tester.tap(find.text(l.commonSave));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: where);
          // Izoh o'rnida xato (bitta matn).
          expect(
            find.descendant(of: row, matching: find.text(l.commonErrRegionInvalid)),
            findsOneWidget,
            reason: where,
          );
          _checkTexts(tester, '$where error');
          await tester.pumpWidget(const SizedBox());
          await tester.pump();
        }
        Intl.defaultLocale = null;
        tester.view.reset();
      });
    }
  }
}
