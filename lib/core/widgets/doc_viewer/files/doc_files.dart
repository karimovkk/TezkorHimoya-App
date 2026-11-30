/// PDF va Word fayllarini ilova ichidagi hujjat ko'ruvchisida ochish
/// (2026-11-20) — ommaviy API.
///
/// ```dart
/// import 'package:tezkor_himoya_app/core/widgets/doc_viewer/files/doc_files.dart';
///
/// // Oddiy: FileOpener.open(file) — PDF/DOCX o'zi ko'ruvchida ochiladi.
/// // O'z tugmalari bilan:
/// final kind = DocFileViewer.kindOf(file);
/// if (kind.viewable) openDocViewer(context, DocFileViewer.argsOf(l, file, kind: kind, actions: [...]));
/// // Faqat manba (masalan, eskiz uchun): DocFileViewer.sourceOf(file)
/// ```
library;

export 'package:tezkor_himoya_app/core/widgets/doc_viewer/files/doc_file_error.dart';
export 'package:tezkor_himoya_app/core/widgets/doc_viewer/files/doc_file_kind.dart';
export 'package:tezkor_himoya_app/core/widgets/doc_viewer/files/doc_file_viewer.dart';
export 'package:tezkor_himoya_app/core/widgets/doc_viewer/files/docx/docx_reader.dart' show DocxDocument, DocxReader;
export 'package:tezkor_himoya_app/core/widgets/doc_viewer/files/pdf_page_images.dart';
