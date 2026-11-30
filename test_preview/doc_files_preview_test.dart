// PDF va Word fayllari hujjat ko'ruvchisida (2026-11-20) — haqiqiy vidjet va
// shriftlar bilan ko'rinish (tarmoq yo'q, sintetik fayllar):
//
//   flutter test test_preview/doc_files_preview_test.dart
//   → build/previews/doc_viewer_docx{,_reading,_zoom,_320_reading_x13,_dark,_error}.png,
//     build/previews/doc_viewer_pdf.png
//
// Word fayli — `test/core/doc_viewer/files/docx_fixture.dart` (`docxPreviewSample`:
// sarlavha, joy va sana tab bilan, ikki chetga tekislangan bandlar, ro'yxatlar,
// jadval, imzo qatori) — haqiqiy o'quvchi (`DocxReader`) bilan o'qiladi. PDF —
// tizim chizuvchisi testda yo'q, uning o'rnida soxta varaq rasmlari.
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_pages_view.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_viewer.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/files/doc_files.dart';

import '../test/core/doc_viewer/files/docx_fixture.dart';
import 'preview_harness.dart';

final _file = DownloadedFile(
  bytes: docxPreviewSample(),
  fileName: 'Ijara_shartnomasi.docx',
  contentType: 'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
);

/// `FileOpener.open` dagidek (nom, "Word hujjati", "Ulashish"), lekin manba
/// shu oqimda o'qilgan — kadrlar barqaror.
DocViewerArgs _docx({String lang = 'uz', DocViewerMode mode = DocViewerMode.pages}) {
  final l = lookupAppLocalizations(previewLocale(lang));
  final doc = DocxReader.read(_file.bytes as Uint8List);
  final args = DocFileViewer.argsOf(l, _file, actions: [_share(l)]);
  return DocViewerArgs(
    title: args.title,
    subtitle: args.subtitle,
    source: DocSource.blocks(doc.blocks, doc.spec),
    actions: args.actions,
    initialMode: mode,
  );
}

DocViewerAction _share(AppLocalizations l) =>
    DocViewerAction(label: l.docFilesShare, icon: AppIcons.share, exports: true, onPressed: (_) {});

Future<void> _close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
}

/// Soxta PDF varaqlari: oq varaqda sarlavha va matn qatorlari (asl PDF o'rnida).
class _FakePdf implements DocPageImages {
  @override
  int get pageCount => 2;

  @override
  ui.Size pageSizePt(int index) => const ui.Size(595.28, 841.89);

  @override
  Future<ui.Image> render(int index, double widthPx) async {
    final w = widthPx.round();
    final h = (widthPx * 841.89 / 595.28).round();
    final k = widthPx / 595.28;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)
      ..drawRect(Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()), Paint()..color = Colors.white);
    final ink = Paint()..color = const Color(0xFF1C1C20);
    final light = Paint()..color = const Color(0xFF9A9AA2);
    if (index == 0) {
      canvas.drawRect(Rect.fromLTWH(200 * k, 70 * k, 195 * k, 14 * k), ink);
      canvas.drawRect(Rect.fromLTWH(160 * k, 92 * k, 275 * k, 7 * k), light);
    }
    for (var i = 0; i < 38; i++) {
      final y = (index == 0 ? 130 : 70) + i * 17.0;
      final width = i % 7 == 6 ? 260.0 : 425.0;
      canvas.drawRect(Rect.fromLTWH(85 * k, y * k, width * k, 6 * k), i % 9 == 0 ? ink : light);
    }
    final picture = recorder.endRecording();
    final image = await picture.toImage(w, h);
    picture.dispose();
    return image;
  }

  @override
  void dispose() {}
}

void main() {
  setUpAll(loadPreviewFonts);

  testWidgets('docx: pages (the original look)', (tester) async {
    await savePreview(tester, 'doc_viewer_docx', DocViewerScreen(args: _docx()));
    await _close(tester);
  });

  testWidgets('docx: reading', (tester) async {
    await savePreview(tester, 'doc_viewer_docx_reading', DocViewerScreen(args: _docx(mode: DocViewerMode.reading)));
    await _close(tester);
  });

  testWidgets('docx: double tap fits the text column', (tester) async {
    await savePreview(tester, 'doc_viewer_docx_zoom', DocViewerScreen(args: _docx()));
    final at = tester.getCenter(find.byType(DocPagesView)) - const Offset(0, 120);
    await tester.tapAt(at);
    await tester.pump(const Duration(milliseconds: 60));
    await tester.tapAt(at);
    await tester.pump(const Duration(milliseconds: 400));
    await captureCurrent(tester, 'doc_viewer_docx_zoom');
    await _close(tester);
  });

  testWidgets('docx: 320 pt, reading ×1.3, cyrillic UI; dark', (tester) async {
    await savePreview(
      tester,
      'doc_viewer_docx_320_reading_x13',
      DocViewerScreen(
        args: _docx(lang: 'uz_Cyrl', mode: DocViewerMode.reading),
      ),
      size: const Size(320, 568),
      textScale: 1.3,
      lang: 'uz_Cyrl',
    );
    await _close(tester);
    await savePreview(tester, 'doc_viewer_docx_dark', DocViewerScreen(args: _docx()), dark: true);
    await _close(tester);
  });

  testWidgets('unreadable file: error state, share stays', (tester) async {
    final l = lookupAppLocalizations(const Locale('uz'));
    const broken = DownloadedFile(bytes: [1, 2, 3, 4], fileName: 'eski_hujjat.docx');
    await savePreview(
      tester,
      'doc_viewer_docx_error',
      DocViewerScreen(args: DocFileViewer.argsOf(l, broken, actions: [_share(l)])),
    );
    await _close(tester);
  });

  testWidgets('pdf: system-drawn pages, "PDF · 2 bet", counter', (tester) async {
    final l = lookupAppLocalizations(const Locale('uz'));
    final file = DownloadedFile(bytes: '%PDF-1.7'.codeUnits, fileName: 'ariza_2026-11-20.pdf');
    final args = DocFileViewer.argsOf(l, file, actions: [_share(l)]);
    await savePreview(
      tester,
      'doc_viewer_pdf',
      DocViewerScreen(
        args: DocViewerArgs(
          title: args.title,
          subtitle: args.subtitle,
          source: DocSource.pages(_FakePdf()),
          actions: args.actions,
        ),
      ),
    );
    await _close(tester);
  });
}
