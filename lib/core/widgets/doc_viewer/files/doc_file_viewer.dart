import 'dart:typed_data';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_source.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_viewer_args.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/files/doc_file_error.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/files/doc_file_kind.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/files/docx/docx_reader.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/files/pdf_page_images.dart';

/// PDF va Word fayllari hujjat ko'ruvchisida — asl ko'rinishda, ilovadan
/// chiqmasdan (2026-11-20). `FileOpener.open` shu bilan ochadi; bo'limlar o'z
/// tugmalari bilan ham ochishi mumkin:
///
/// ```dart
/// final kind = DocFileViewer.kindOf(file);
/// if (kind.viewable) {
///   openDocViewer(context, DocFileViewer.argsOf(l, file, kind: kind, actions: [...]));
/// }
/// ```
abstract final class DocFileViewer {
  /// Fayl turi ([DocFileKind.of]): nom bo'lmasa — [fallbackName] kengaytmasi.
  static DocFileKind kindOf(DownloadedFile file, {String fallbackName = ''}) => DocFileKind.of(
    file.bytes,
    fileName: file.fileName.isNotEmpty ? file.fileName : fallbackName,
    contentType: file.contentType,
  );

  /// Ko'ruvchi manbai (yuklanadigan): PDF — tizim chizgan varaqlar (har
  /// yuklashda yangi nusxa, ko'ruvchi yopilganda bo'shatiladi), Word — bloklar
  /// (alohida isolate'da o'qiladi). Ochib bo'lmasa — ko'ruvchida xato holati
  /// ([DocFileException], "Qayta urinish" bilan).
  static DocSource sourceOf(DownloadedFile file, {DocFileKind? kind}) {
    final bytes = file.bytes is Uint8List ? file.bytes as Uint8List : Uint8List.fromList(file.bytes);
    return switch (kind ?? kindOf(file)) {
      DocFileKind.pdf => DocSource.load(() async => DocSource.pages(await PdfPageImages.open(bytes))),
      DocFileKind.docx => DocSource.load(() async {
        final doc = await DocxReader.readInBackground(bytes);
        return DocSource.blocks(doc.blocks, doc.spec);
      }),
      DocFileKind.other => DocSource.load(() async => throw DocFileException(DocFileProblem.unsupported)),
    };
  }

  /// Sarlavha: fayl nomi o'qiladigan ko'rinishda — yo'lsiz, kengaytmasiz,
  /// "_" o'rnida bo'shliq. Nom yo'q yoki mashina nomi (UUID, uzun raqam) — "Hujjat".
  static String titleOf(AppLocalizations l, DownloadedFile file, {String fallbackName = ''}) {
    var name = (file.fileName.isNotEmpty ? file.fileName : fallbackName).trim();
    if (name.contains('%')) {
      try {
        name = Uri.decodeComponent(name);
      } catch (_) {}
    }
    name = name.split(RegExp(r'[\\/]')).last;
    final dot = name.lastIndexOf('.');
    if (dot > 0 && name.length - dot <= 6) name = name.substring(0, dot);
    name = name.replaceAll('_', ' ').replaceAll(RegExp(r'\s+'), ' ').trim();
    return name.isEmpty || _machineName(name) ? l.docFilesUntitled : name;
  }

  static bool _machineName(String name) {
    final compact = name.replaceAll(RegExp(r'[\s-]'), '');
    return RegExp(r'^[0-9a-fA-F]{16,}$').hasMatch(compact) ||
        RegExp(r'^\d{6,}$').hasMatch(compact) ||
        const {'file', 'fayl', 'document', 'hujjat'}.contains(name.toLowerCase());
  }

  /// Tur yozuvi (sarlavha ostida; varaqlar sonini ko'ruvchi qo'shadi:
  /// "PDF · 3 bet", "Word hujjati · 2 bet").
  static String subtitleOf(AppLocalizations l, DocFileKind kind) =>
      kind == DocFileKind.pdf ? l.docFilesPdf : l.docFilesWord;

  /// Ko'ruvchi ma'lumoti: nom ([title] yoki fayl nomidan), tur, manba va
  /// [actions]. Foydalanuvchining o'z fayli — standart himoyasiz ([protected]).
  static DocViewerArgs argsOf(
    AppLocalizations l,
    DownloadedFile file, {
    DocFileKind? kind,
    String fallbackName = '',
    String? title,
    List<DocViewerAction> actions = const [],
    bool protected = false,
  }) {
    final k = kind ?? kindOf(file, fallbackName: fallbackName);
    return DocViewerArgs(
      title: title ?? titleOf(l, file, fallbackName: fallbackName),
      subtitle: subtitleOf(l, k),
      source: sourceOf(file, kind: k),
      actions: actions,
      protected: protected,
    );
  }
}
