/// Hujjat ko'ruvchisi (2026-11-20, "Varaq + O'qish") — ommaviy API.
///
/// ```dart
/// import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_viewer.dart';
///
/// openDocViewer(context, DocViewerArgs(
///   title: serverText(context, template.title),
///   subtitle: l.documentsViewSample,          // "Namuna" (+ "· 2 bet" o'zi)
///   source: DocSource.text(renderedText, labels: {'court_name': 'Sud nomi'}),
///   protected: true,                          // namuna — ekran himoyasi
///   actions: [DocViewerAction(label: …, icon: AppIcons.editNote, primary: true, onPressed: (ctx) => …)],
/// ));
/// ```
///
/// Manbalar: [DocSource.text] (backend matni), [DocSource.blocks] (DOCX →
/// [DocBlock]), [DocSource.pages] (PDF → [DocPageImages]), [DocSource.load].
/// Kichik eskiz — [DocPageThumbnail]; sahifa ichida o'qish — [DocReadingView].
library;

export 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_blocks.dart';
export 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_layout.dart' show DocLayout, DocPage;
export 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_page_thumbnail.dart';
export 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_palette.dart';
export 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_reading_view.dart';
export 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_source.dart';
export 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_text_parser.dart'
    show docKeepNumbers, docParagraphIndentMm, parseDocText;
export 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_viewer_args.dart';
export 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_viewer_screen.dart' show DocViewerScreen, openDocViewer;
