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
import 'package:tezkor_himoya_app/features/documents/ui/document_request_screen.dart';
import 'package:tezkor_himoya_app/features/documents/ui/document_requests_screen.dart';
import 'package:tezkor_himoya_app/features/documents/ui/documents_catalog_screen.dart';
import 'package:tezkor_himoya_app/features/documents/ui/widgets/doc_flow_tile.dart';

import '../../../test_preview/fakes/base_fakes.dart';
import '../../../test_preview/fakes/documents_fakes.dart';
import '../../../test_preview/preview_harness.dart' show loadPreviewFonts, previewLocale;

// Katalog, "Yuridik hujjatlarim" va so'rov sahifasining hamma ko'rinadigan
// bosqichlari (faqat ko'rish) haqiqiy shriftlar bilan:
// 320–430 pt × uz / uz_Cyrl / ru / en × tizim matni ×1 / ×1,3 / ×2 — hech
// narsa "…" bilan kesilmaydi, so'z o'rtasidan bo'linmaydi, toshib ketmaydi.
// Ma'lumot — xotiradagi soxta ombor (tarmoq yo'q).

/// Ekran ilova temasi va tilida, [scale] matn kattaligida; [height] — hamma narsa qurilsin.
Future<void> _pump(
  WidgetTester tester,
  Widget screen, {
  required double width,
  required String lang,
  double scale = 1,
  double height = 900,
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
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [...basePreviewOverrides(), prefsProvider.overrideWithValue(prefs), ...documentsPreviewOverrides()],
      child: MaterialApp(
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
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: screen,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// Daraxt yopiladi: tekshiruv taymerlari to'xtaydi.
Future<void> _close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
}

/// Hech bir matn kesilmagan, so'z o'rtasidan bo'linmagan va hech narsa toshmagan.
/// Matn maydonlari (yo'riqnoma bir qatorli) — tashqarida; "Yuridik hujjatlarim"
/// kartasining izohi ham tekshiriladi (2026-11-20 dan "…" yo'q).
void _expectWhole(WidgetTester tester, String where) {
  expect(tester.takeException(), isNull, reason: '$where: layout error (overflow?)');
  final skip = {...find.descendant(of: find.byType(InputDecorator), matching: find.byType(RichText)).evaluate()};
  for (final e in find.byType(RichText).evaluate()) {
    if (skip.contains(e)) continue;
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

  const langs = ['uz', 'uz_Cyrl', 'ru', 'en'];
  const scales = [1.0, 1.3, 2.0];

  for (final width in [320.0, 375.0, 430.0]) {
    for (final lang in langs) {
      for (final scale in scales) {
        testWidgets('catalog and my documents: nothing cut ($width pt, $lang, text ×$scale)', (tester) async {
          await _pump(
            tester,
            const DocumentsCatalogScreen(),
            width: width,
            lang: lang,
            scale: scale,
            height: 1400 * scale + 600,
          );
          _expectWhole(tester, 'catalog');
          await _close(tester);

          // Hamma karta qurilsin (ish kartalari baland, katta matnda — yanada).
          await _pump(
            tester,
            const DocumentRequestsScreen(),
            width: width,
            lang: lang,
            scale: scale,
            height: 2600 * scale + 1400,
          );
          expect(find.byType(DocFlowTile), findsNWidgets(5), reason: 'every card is built');
          _expectWhole(tester, 'my documents');
          await _close(tester);
        });
      }
    }
  }

  for (final width in [320.0, 430.0]) {
    for (final lang in [...langs, 'uz_Latn']) {
      for (final scale in scales) {
        testWidgets('request page, every stage: nothing cut ($width pt, $lang, text ×$scale)', (tester) async {
          for (final id in [
            documentsPreviewLawyerRequestId,
            documentsPreviewWaitRequestId,
            documentsPreviewGeneratingRequestId,
            documentsPreviewClosedRequestId,
            documentsPreviewRequestId,
          ]) {
            await _pump(
              tester,
              DocumentRequestScreen(requestId: id),
              width: width,
              lang: lang,
              scale: scale,
              height: 2200 * scale + 800,
            );
            _expectWhole(tester, id);
            await _close(tester);
          }
        });
      }
    }
  }
}
