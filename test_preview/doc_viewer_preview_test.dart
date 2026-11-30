// Hujjat ko'ruvchisi (2026-11-20, "Varaq + O'qish") — haqiqiy vidjet va
// shriftlar bilan ko'rinish (tarmoq yo'q):
//
//   flutter test test_preview/doc_viewer_preview_test.dart
//   → build/previews/doc_viewer_{pages,reading,zoom,dark,dark_reading,320,320_reading_x13,
//                                320_x2,320_reading_x2(_scrolled),filled,table,table_reading,legal,
//                                thumbnail,loading}.png
//
// Hujjat matni — `fakes/doc_viewer_fakes.dart` (kirill da'vo arizasi — 2 varaq,
// lotin shablon, to'ldirish ko'rinishi, DOCX bloklari jadval bilan).
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_pages_view.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_viewer.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';

import 'fakes/doc_viewer_fakes.dart';
import 'preview_harness.dart';

const _small = Size(320, 568);

/// Namuna: himoyalangan, ikkinchi darajali "Yopish" va asosiy "Tushunarli".
DocViewerArgs _sample({DocViewerMode mode = DocViewerMode.pages, String text = docViewerCyrlText}) => DocViewerArgs(
  title: docViewerCyrlTitle,
  subtitle: 'Namuna',
  source: DocSource.text(text),
  protected: true,
  initialMode: mode,
  actions: [
    DocViewerAction(label: 'Yopish', icon: AppIcons.close, onPressed: (_) {}),
    DocViewerAction(label: 'Tushunarli', icon: AppIcons.check, primary: true, onPressed: (_) {}),
    // Himoyalangan namunada chiqmaydi.
    DocViewerAction(label: 'Ulashish', icon: AppIcons.share, exports: true, onPressed: (_) {}),
  ],
);

/// Joriy kadr (savePreview'dan keyingi bosish va animatsiyalar bilan).
Future<void> _capture(WidgetTester tester, String name) async {
  for (var i = 0; i < 4; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 60)));
    await tester.pump(const Duration(milliseconds: 200));
  }
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byWidgetPredicate((w) => w is RepaintBoundary && w.key is GlobalKey).first,
  );
  final file = File('build/previews/$name.png');
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 3);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    await file.parent.create(recursive: true);
    await file.writeAsBytes(data!.buffer.asUint8List());
  });
}

Future<void> _close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
}

void main() {
  setUpAll(loadPreviewFonts);

  testWidgets('pages (the original look)', (tester) async {
    await savePreview(tester, 'doc_viewer_pages', DocViewerScreen(args: _sample()));
    await _close(tester);
  });

  testWidgets('reading', (tester) async {
    await savePreview(tester, 'doc_viewer_reading', DocViewerScreen(args: _sample(mode: DocViewerMode.reading)));
    await _close(tester);
  });

  testWidgets('double tap: text column fits the screen', (tester) async {
    await savePreview(tester, 'doc_viewer_zoom', DocViewerScreen(args: _sample()));
    final at = tester.getCenter(find.byType(DocPagesView));
    await tester.tapAt(at);
    await tester.pump(const Duration(milliseconds: 60));
    await tester.tapAt(at);
    await tester.pump(const Duration(milliseconds: 400));
    await _capture(tester, 'doc_viewer_zoom');
    await _close(tester);
  });

  testWidgets('dark: sheets stay white, reading is dark', (tester) async {
    await savePreview(tester, 'doc_viewer_dark', DocViewerScreen(args: _sample()), dark: true);
    await _close(tester);
    await savePreview(
      tester,
      'doc_viewer_dark_reading',
      DocViewerScreen(args: _sample(mode: DocViewerMode.reading)),
      dark: true,
    );
    await _close(tester);
  });

  testWidgets('320 pt (pages; reading ×1.3 in cyrillic UI)', (tester) async {
    await savePreview(tester, 'doc_viewer_320', DocViewerScreen(args: _sample()), size: _small);
    await _close(tester);
    await savePreview(
      tester,
      'doc_viewer_320_reading_x13',
      DocViewerScreen(args: _sample(mode: DocViewerMode.reading)),
      size: _small,
      textScale: 1.3,
      lang: 'uz_Cyrl',
    );
    await _close(tester);
  });

  testWidgets('320 pt × text ×2 (ru UI): words never split, buttons fit', (tester) async {
    await savePreview(
      tester,
      'doc_viewer_320_x2',
      DocViewerScreen(args: _sample()),
      size: _small,
      textScale: 2,
      lang: 'ru',
    );
    await _close(tester);
    await savePreview(
      tester,
      'doc_viewer_320_reading_x2',
      DocViewerScreen(args: _sample(mode: DocViewerMode.reading)),
      size: _small,
      textScale: 2,
      lang: 'ru',
    );
    // Pastga surilganda: sarlavha ixcham (izoh yig'iladi), suzuvchi boshqaruv yashirin —
    // hujjatga joy ko'payadi.
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -260));
    await tester.pump(const Duration(milliseconds: 400));
    await _capture(tester, 'doc_viewer_320_reading_x2_scrolled');
    await _close(tester);
  });

  testWidgets('fill preview: progress banner and continue', (tester) async {
    await savePreview(
      tester,
      'doc_viewer_filled',
      DocViewerScreen(
        args: DocViewerArgs(
          title: docViewerLatnTitle,
          subtitle: "Hujjat ko'rinishi",
          source: DocSource.text(docViewerFilledText),
          banner: const _FilledBanner(percent: 57, left: 2),
          actions: [
            DocViewerAction(
              label: "To'ldirishni davom ettirish",
              icon: AppIcons.editNote,
              primary: true,
              onPressed: (_) {},
            ),
          ],
        ),
      ),
    );
    await _close(tester);
  });

  testWidgets('DOCX blocks: table with merged cells, list (pages and reading)', (tester) async {
    final args = DocViewerArgs(
      title: 'Hisob-kitob (Word fayl)',
      subtitle: 'Tayyor hujjat',
      source: DocSource.blocks(docViewerTableBlocks()),
      actions: [
        DocViewerAction(label: 'Ulashish', icon: AppIcons.share, exports: true, onPressed: (_) {}),
        DocViewerAction(label: 'Saqlash', icon: AppIcons.download, primary: true, onPressed: (_) {}),
      ],
    );
    await savePreview(tester, 'doc_viewer_table', DocViewerScreen(args: args));
    await _close(tester);
    await savePreview(
      tester,
      'doc_viewer_table_reading',
      DocViewerScreen(
        args: DocViewerArgs(
          title: args.title,
          subtitle: args.subtitle,
          source: args.source,
          actions: args.actions,
          initialMode: DocViewerMode.reading,
        ),
      ),
    );
    await _close(tester);
  });

  testWidgets('platform document (braces are text), reading', (tester) async {
    await savePreview(
      tester,
      'doc_viewer_legal',
      DocViewerScreen(
        args: const DocViewerArgs(
          title: 'Foydalanish shartlari',
          source: DocSource.text(docViewerLegalText, placeholders: false),
          initialMode: DocViewerMode.reading,
        ),
      ),
    );
    await _close(tester);
  });

  testWidgets('thumbnail on a desk with the view button (template page)', (tester) async {
    await savePreview(tester, 'doc_viewer_thumbnail', const _ThumbnailDemo());
    await _close(tester);
  });

  testWidgets('loading skeleton', (tester) async {
    final never = Completer<DocSource>();
    await savePreview(
      tester,
      'doc_viewer_loading',
      DocViewerScreen(
        args: DocViewerArgs(title: docViewerLatnTitle, subtitle: 'Namuna', source: DocSource.load(() => never.future)),
      ),
    );
    await _close(tester);
  });
}

/// To'ldirish ko'rinishi: tepada qancha to'ldirilgani (bir rangli — ko'k).
class _FilledBanner extends StatelessWidget {
  const _FilledBanner({required this.percent, required this.left});

  final int percent;
  final int left;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    return ColoredBox(
      color: dark ? cs.surfaceContainerLow : cs.surface,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: 12,
              children: [
                Text("$percent% to'ldirildi", style: theme.textTheme.labelLarge),
                Text('$left ta majburiy maydon qoldi', style: theme.textTheme.bodySmall),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: percent / 100,
                minHeight: 6,
                backgroundColor: cs.primary.withValues(alpha: 0.12),
                color: cs.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Shablon sahifasidagi "stol": birinchi varaq eskizi (orqada keyingi varaq
/// cheti) va "Hujjatni ko'rish" — namuna joylashuvi uchun (haqiqiy sahifa —
/// `features/documents`).
class _ThumbnailDemo extends StatelessWidget {
  const _ThumbnailDemo();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return Scaffold(
      appBar: AppBar(leading: const BackButton()),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            decoration: BoxDecoration(
              color: cs.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(AppTheme.radiusLg + 4),
            ),
            padding: const EdgeInsets.fromLTRB(16, 22, 16, 16),
            child: Column(
              children: [
                const DocPageThumbnail(source: DocSource.text(docViewerCyrlText)),
                const SizedBox(height: 20),
                WideButton(label: "Hujjatni ko'rish", icon: AppIcons.visibility, onPressed: () {}),
                const SizedBox(height: 10),
                Text("To'liq namuna · 2 bet", textAlign: TextAlign.center, style: theme.textTheme.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
