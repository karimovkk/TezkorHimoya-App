import 'dart:typed_data';

import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_viewer.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/files/doc_files.dart';

import '../../../../test_preview/preview_harness.dart' show loadPreviewFonts, previewLocale;
import 'docx_fixture.dart';

// Word fayli ko'ruvchida (FileOpener yo'li: nom, "Word hujjati · N bet",
// "Ulashish"): 320–430 pt × uz/uz_Cyrl/ru/en × matn ×1/1,3/2, haqiqiy
// shriftlar bilan — hech narsa toshib chiqmaydi, nom va tugma yozuvi kesilmaydi.

void main() {
  setUpAll(loadPreviewFonts);

  final bytes = docxPreviewSample();
  final doc = DocxReader.read(bytes);
  final file = DownloadedFile(bytes: bytes, fileName: 'Ijara_shartnomasi_Karimov_A_B_va_Rahimova_D_Sh_2026-yil.docx');

  DocViewerArgs args(AppLocalizations l, {DocViewerMode mode = DocViewerMode.pages}) {
    final a = DocFileViewer.argsOf(
      l,
      file,
      actions: [DocViewerAction(label: l.docFilesShare, icon: AppIcons.share, exports: true, onPressed: (_) {})],
    );
    return DocViewerArgs(
      title: a.title,
      subtitle: a.subtitle,
      source: DocSource.blocks(doc.blocks, doc.spec),
      actions: a.actions,
      initialMode: mode,
    );
  }

  for (final lang in ['uz', 'uz_Cyrl', 'ru', 'en']) {
    for (final width in [320.0, 430.0]) {
      for (final scale in [1.0, 1.3, 2.0]) {
        testWidgets('$lang · $width pt · ×$scale', (tester) async {
          tester.view.physicalSize = Size(width, 700) * 3;
          tester.view.devicePixelRatio = 3;
          addTearDown(tester.view.reset);
          final locale = previewLocale(lang);
          final l = lookupAppLocalizations(locale);
          for (final mode in DocViewerMode.values) {
            await tester.pumpWidget(
              MaterialApp(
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
                home: DocViewerScreen(args: args(l, mode: mode)),
              ),
            );
            await tester.pump(const Duration(milliseconds: 500));
            expect(tester.takeException(), isNull, reason: '$mode');
            expect(find.text('Ijara shartnomasi Karimov A B va Rahimova D Sh 2026-yil'), findsOneWidget);
            expect(find.textContaining(l.docFilesWord), findsOneWidget);
            // "Ulashish" — to'liq, kesilmagan.
            final share = find.text(l.docFilesShare);
            expect(share, findsOneWidget);
            final text = tester.widget<Text>(share);
            expect(text.overflow, isNot(TextOverflow.ellipsis));
            final paragraph = tester.renderObject<RenderParagraph>(
              find.descendant(of: share, matching: find.byType(RichText)),
            );
            expect(paragraph.didExceedMaxLines, isFalse, reason: 'share label fits');
          }
          await tester.pumpWidget(const SizedBox());
        });
      }
    }
  }

  test('fixture parses to more than a handful of blocks', () {
    expect(doc.blocks.length, greaterThan(10));
    expect(Uint8List.fromList(bytes).length, greaterThan(1000));
  });
}
