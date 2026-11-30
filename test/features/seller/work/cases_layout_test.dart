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
import 'package:tezkor_himoya_app/features/seller/data/work/case_ai_api.dart';
import 'package:tezkor_himoya_app/features/seller/ui/case_detail_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/cases_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/case_compact_card.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/case_job_card.dart';

import '../../../../test_preview/fakes/base_fakes.dart';
import '../../../../test_preview/fakes/seller_work_fakes.dart';
import '../../../../test_preview/preview_harness.dart' show loadPreviewFonts, previewLocale;
import 'work_layout_harness.dart';

// "Mening ishlarim" (2026-11-21, advokat v3 "A") haqiqiy shriftlar bilan:
// 320–430 pt × uz / uz_Cyrl / ru / en × tizim matni ×1 / ×1,3 / ×2 — hech
// narsa "…" bilan kesilmaydi, so'z o'rtasidan bo'linmaydi, toshib ketmaydi;
// pastki oynadagi maydon yorliqlari ham butun.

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

/// Tarmoqsiz AI vositasi: har vositaga uzun natija.
class _CaseAi implements CaseAiApi {
  @override
  Future<CaseAiResult> run(String caseId, CaseAiTool tool, {List<String> fileVersionIds = const []}) async =>
      const CaseAiResult(
        id: 'r1',
        result:
            'Ish xulosasi: mijoz asossiz bo\'shatilgan, ishga tiklash va majburiy progul uchun haq undirish talab '
            'qilinadi. Yetishmayotgan hujjatlar: mehnat daftarchasi nusxasi, buyruq, guvohlar ko\'rsatmalari.',
      );
}

class _NoStore implements CaseAiStore {
  @override
  Future<CaseAiApproved?> read(String userId, String caseId, CaseAiTool tool) async => null;

  @override
  Future<CaseAiApproved> write(String userId, String caseId, CaseAiTool tool, String text, DateTime at) async =>
      CaseAiApproved(text: text, at: at);

  @override
  Future<void> wipe({String keep = ''}) async {}
}

void main() {
  setUpAll(loadPreviewFonts);

  for (final width in layoutWidths) {
    for (final lang in layoutLangs) {
      for (final scale in layoutScales) {
        testWidgets('list, the case page and its sheet: nothing cut ($width pt, $lang, text ×$scale)', (tester) async {
          final l = lookupAppLocalizations(previewLocale(lang));
          await pumpWorkScreen(
            tester,
            const CasesScreen(),
            width: width,
            lang: lang,
            scale: scale,
            height: 1800 * scale + 900,
            dark: lang == 'ru' && scale == 1.3,
          );
          expect(find.byType(CaseJobCard), findsNWidgets(3), reason: 'every open case is built');
          expect(find.byType(CaseCompactCard), findsNWidgets(2));
          expectWorkWhole(tester, 'list');
          await closeWorkScreen(tester);

          await pumpWorkScreen(
            tester,
            const CaseDetailScreen(caseId: sellerWorkPreviewCaseId),
            width: width,
            lang: lang,
            scale: scale,
            height: 1900 * scale + 700,
          );
          await openWorkCapsules(tester);
          expectWorkWhole(tester, 'case page');
          expectWorkTargets(tester, 'case page');

          // "Holat va bosqichni yangilash" oynasi.
          await tester.ensureVisible(find.text(l.sellerWorkV3CaseUpdate));
          await workFrames(tester, 3);
          await tester.tap(find.text(l.sellerWorkV3CaseUpdate));
          await workFrames(tester, 6);
          expect(find.byType(BottomSheet), findsOneWidget);
          expectWorkFieldsWhole(tester, 'edit sheet');
          expectWorkWhole(tester, 'edit sheet');
          await closeWorkScreen(tester);
        });
      }
    }
  }

  // 2026-11-23: qidiruv va "Holat" oynasi, AI vositalari natijasi — eng tor va
  // eng keng ekranda, hamma tilda; biri qorong'ida.
  for (final width in [320.0, 430.0]) {
    for (final lang in layoutLangs) {
      for (final scale in layoutScales) {
        testWidgets('status sheet and the AI result sheet: nothing cut ($width pt, $lang, text ×$scale)', (
          tester,
        ) async {
          final extra = <Override>[
            caseAiApiProvider.overrideWithValue(_CaseAi()),
            caseAiStoreProvider.overrideWithValue(_NoStore()),
          ];
          final dark = lang == 'en';
          var l = await _pumpWith(
            tester,
            const CasesScreen(),
            width: width,
            lang: lang,
            scale: scale,
            extra: extra,
            height: 1400 * scale + 600,
            dark: dark,
          );
          await tester.tap(find.byIcon(AppIcons.filters));
          await workFrames(tester, 6);
          expect(find.text(l.aiWorkCaseStatus), findsOneWidget);
          expectWorkWhole(tester, 'status sheet');
          expectWorkTargets(tester, 'status sheet');
          await closeWorkScreen(tester);

          l = await _pumpWith(
            tester,
            const CaseDetailScreen(caseId: sellerWorkPreviewCaseId),
            width: width,
            lang: lang,
            scale: scale,
            extra: extra,
            height: 2200 * scale + 700,
            dark: dark,
          );
          await tester.ensureVisible(find.text(l.aiWorkCaseTools));
          await tester.tap(find.text(l.aiWorkCaseTools));
          await workFrames(tester, 6);
          expectWorkWhole(tester, 'AI capsule');
          await tester.ensureVisible(find.text(l.aiWorkCaseToolMissingDocs));
          await tester.tap(find.text(l.aiWorkCaseToolMissingDocs));
          await workFrames(tester, 8);
          expect(find.text(l.aiWorkCaseEditHint), findsOneWidget);
          expectWorkWhole(tester, 'AI result sheet');
          expectWorkTargets(tester, 'AI result sheet');
          await closeWorkScreen(tester);
        });
      }
    }
  }
}
