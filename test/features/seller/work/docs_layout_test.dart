import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart' show Intl;
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/editor_source.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/work_upload.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/seller_docs_repository.dart';
import 'package:tezkor_himoya_app/features/seller/ui/seller_document_request_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/seller_documents_list_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/doc_pool_card.dart';

import '../../../../test_preview/fakes/base_fakes.dart';
import '../../../../test_preview/fakes/seller_work_fakes.dart';
import '../../../../test_preview/preview_harness.dart' show loadPreviewFonts, previewLocale;
import 'work_layout_harness.dart';

// Hujjat so'rovlari (2026-11-21, advokat v3 "A") haqiqiy shriftlar bilan:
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

/// Tarmoqsiz muharrir manbalari (hamma tur, mijozning ikki fayli).
class _Sources implements EditorSourcesRepository {
  @override
  Future<EditorSources> sources(String recordId) async => EditorSources.fromJson({
    'current_source': 'template',
    'options': [
      {'source_type': 'template'},
      {'source_type': 'blank'},
      {'source_type': 'ai_draft'},
      {
        'source_type': 'attachment',
        'attachment_id': 'a1',
        'title': 'turar_joy_ijarasi_shartnomasi_mijoz_varianti.docx',
        'note': 'Mijoz 21-noyabrda yukladi',
      },
    ],
  }, recordId: recordId);

  @override
  Future<EditorSources> pick(String recordId, EditorSource o) => sources(recordId);

  @override
  Future<EditorSources> upload(String recordId, WorkUpload file, {String note = ''}) => sources(recordId);
}

void main() {
  setUpAll(loadPreviewFonts);

  for (final width in layoutWidths) {
    for (final lang in layoutLangs) {
      for (final scale in layoutScales) {
        testWidgets('lists and the claimed request: nothing cut ($width pt, $lang, text ×$scale)', (tester) async {
          final l = lookupAppLocalizations(previewLocale(lang));
          await pumpWorkScreen(
            tester,
            const SellerDocumentsListScreen(),
            width: width,
            lang: lang,
            scale: scale,
            height: 1700 * scale + 900,
          );
          expect(find.byType(DocPoolCard), findsNWidgets(2), reason: 'every pool card is built');
          expectWorkWhole(tester, 'pool');
          expectWorkTargets(tester, 'pool');
          for (final f in [l.sellerWorkStageActive, l.sellerWorkStageCompleted]) {
            await tester.tap(find.text(f));
            await workFrames(tester, 8);
            expectWorkWhole(tester, f);
          }
          await closeWorkScreen(tester);

          await pumpWorkScreen(
            tester,
            const SellerDocumentRequestScreen(requestId: sellerWorkPreviewDocumentId),
            width: width,
            lang: lang,
            scale: scale,
            height: 4200 * scale + 900,
          );
          await openWorkCapsules(tester);
          expectWorkWhole(tester, 'claimed request');
          expectWorkFieldsWhole(tester, 'claimed request');
          await closeWorkScreen(tester);
        });
      }
    }
  }

  // Yuborilgan va eski yozuv — eng tor va eng keng ekranda, hamma tilda (+ yangi lotin); biri qorong'ida.
  for (final width in [320.0, 430.0]) {
    for (final lang in [...layoutLangs, 'uz_Latn']) {
      for (final scale in layoutScales) {
        testWidgets('sent and old records: nothing cut ($width pt, $lang, text ×$scale)', (tester) async {
          for (final id in ['doc-done', 'doc-legacy']) {
            await pumpWorkScreen(
              tester,
              SellerDocumentRequestScreen(requestId: id),
              width: width,
              lang: lang,
              scale: scale,
              height: 2600 * scale + 600,
              dark: id == 'doc-done',
            );
            await openWorkCapsules(tester);
            expectWorkWhole(tester, id);
            await closeWorkScreen(tester);
          }
        });
      }
    }
  }

  // 2026-11-23: filtrlar oynasi va "Muharrir nimadan boshlansin?" oynasi.
  for (final width in [320.0, 430.0]) {
    for (final lang in layoutLangs) {
      for (final scale in layoutScales) {
        testWidgets('filters and editor source sheets: nothing cut ($width pt, $lang, text ×$scale)', (tester) async {
          final extra = <Override>[editorSourcesRepositoryProvider.overrideWithValue(_Sources())];
          final dark = lang == 'uz_Cyrl';
          var l = await _pumpWith(
            tester,
            const SellerDocumentsListScreen(),
            width: width,
            lang: lang,
            scale: scale,
            extra: extra,
            height: 1800 * scale + 800,
            dark: dark,
          );
          await tester.tap(find.byIcon(AppIcons.filters));
          await workFrames(tester, 6);
          expect(find.text(l.aiWorkFlow), findsOneWidget);
          expectWorkWhole(tester, 'filters sheet');
          await closeWorkScreen(tester);

          l = await _pumpWith(
            tester,
            const SellerDocumentRequestScreen(requestId: sellerWorkPreviewDocumentId),
            width: width,
            lang: lang,
            scale: scale,
            extra: extra,
            height: 4200 * scale + 900,
            dark: dark,
          );
          await tester.ensureVisible(find.text(l.sellerWorkV3DocEditor));
          await tester.tap(find.text(l.sellerWorkV3DocEditor));
          await workFrames(tester, 6);
          await tester.ensureVisible(find.text(l.aiWorkSourceEntry));
          await tester.tap(find.text(l.aiWorkSourceEntry));
          await workFrames(tester, 8);
          expect(find.text(l.aiWorkSourceTitle), findsOneWidget);
          expectWorkWhole(tester, 'editor source sheet');
          expectWorkTargets(tester, 'editor source sheet');
          await closeWorkScreen(tester);
        });
      }
    }
  }
}
