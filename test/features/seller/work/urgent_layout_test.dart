import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart' show Intl;
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/features/seller/ui/assigned_urgent_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/seller_urgent_list_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/case_compact_card.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/urgent_job_card.dart';

import '../../../../test_preview/fakes/base_fakes.dart';
import '../../../../test_preview/fakes/seller_work_fakes.dart';
import '../../../../test_preview/preview_harness.dart' show loadPreviewFonts, previewLocale;
import 'work_layout_harness.dart';

// Tezkor so'rovlar (2026-11-21, advokat v3 "A") haqiqiy shriftlar bilan:
// 320–430 pt × uz / uz_Cyrl / ru / en × tizim matni ×1 / ×1,3 / ×2 — hech
// narsa "…" bilan kesilmaydi, so'z o'rtasidan bo'linmaydi, toshib ketmaydi.

/// [pumpWorkScreen] kabi, lekin qo'shimcha soxta provayderlar bilan
/// (2026-11-23: AI vositalari, muharrir manbalari — tarmoqsiz).
Future<AppLocalizations> _pumpWith(
  WidgetTester tester,
  Widget screen, {
  required double width,
  required String lang,
  required double scale,
  required List<Override> extra,
  double height = 1600,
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
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [...sellerBasePreviewOverrides(), ...sellerWorkPreviewOverrides(), ...extra],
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
  return lookupAppLocalizations(locale);
}

void main() {
  setUpAll(loadPreviewFonts);

  for (final width in layoutWidths) {
    for (final lang in layoutLangs) {
      for (final scale in layoutScales) {
        testWidgets('list and the live request: nothing cut ($width pt, $lang, text ×$scale)', (tester) async {
          await pumpWorkScreen(
            tester,
            const SellerUrgentListScreen(),
            width: width,
            lang: lang,
            scale: scale,
            height: 2400 * scale + 1200,
          );
          expect(find.byType(UrgentJobCard), findsNWidgets(3), reason: 'every active card is built');
          expect(find.byType(CaseCompactCard), findsNWidgets(2));
          expectWorkWhole(tester, 'list');
          expectWorkTargets(tester, 'list');
          await closeWorkScreen(tester);

          await pumpWorkScreen(
            tester,
            const AssignedUrgentScreen(requestId: sellerWorkPreviewUrgentId),
            width: width,
            lang: lang,
            scale: scale,
            height: 2400 * scale + 800,
          );
          await openWorkCapsules(tester);
          expectWorkWhole(tester, 'live request');
          await closeWorkScreen(tester);
        });
      }
    }
  }

  // Qolgan holatlar — eng tor va eng keng ekranda, hamma tilda (+ yangi lotin) va qorong'ida.
  for (final width in [320.0, 430.0]) {
    for (final lang in [...layoutLangs, 'uz_Latn']) {
      for (final scale in layoutScales) {
        testWidgets('other states and the completion sheet: nothing cut ($width pt, $lang, text ×$scale)', (
          tester,
        ) async {
          for (final id in [sellerWorkPreviewScheduledUrgentId, 'urg-done', 'urg-cancelled']) {
            await pumpWorkScreen(
              tester,
              AssignedUrgentScreen(requestId: id),
              width: width,
              lang: lang,
              scale: scale,
              height: 1800 * scale + 600,
              dark: id == 'urg-done',
            );
            await openWorkCapsules(tester);
            expectWorkWhole(tester, id);
            await closeWorkScreen(tester);
          }

          // Chatni yakunlash oynasi: yorliq qisqa ("Xulosa"), "ixtiyoriy" — izohda.
          final l = lookupAppLocalizations(previewLocale(lang));
          await pumpWorkScreen(
            tester,
            const AssignedUrgentScreen(requestId: 'urg-chat'),
            width: width,
            lang: lang,
            scale: scale,
            height: 1400 * scale + 600,
          );
          await tester.ensureVisible(find.text(l.sellerWorkUrgentCompleteChat));
          await workFrames(tester, 3);
          await tester.tap(find.text(l.sellerWorkUrgentCompleteChat));
          await workFrames(tester, 6);
          expect(find.byType(BottomSheet), findsOneWidget);
          expectWorkFieldsWhole(tester, 'complete sheet');
          expectWorkWhole(tester, 'complete sheet');
          await closeWorkScreen(tester);
        });
      }
    }
  }

  // 2026-11-23: filtrlar oynasi (kim olgan, xizmat turi, davr, saralash).
  for (final width in [320.0, 430.0]) {
    for (final lang in layoutLangs) {
      for (final scale in layoutScales) {
        testWidgets('the filters sheet: nothing cut ($width pt, $lang, text ×$scale)', (tester) async {
          final l = await _pumpWith(
            tester,
            const SellerUrgentListScreen(),
            width: width,
            lang: lang,
            scale: scale,
            extra: const [],
            height: 1800 * scale + 800,
            dark: lang == 'ru',
          );
          await tester.tap(find.byIcon(AppIcons.filters));
          await workFrames(tester, 6);
          expect(find.text(l.aiWorkKind), findsOneWidget);
          expectWorkWhole(tester, 'filters sheet');
          expectWorkTargets(tester, 'filters sheet');
          await closeWorkScreen(tester);
        });
      }
    }
  }
}
