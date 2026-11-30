import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/security/app_lock_trip.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/file_opener.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_viewer.dart';

import 'doc_request.dart';
import 'doc_request_errors.dart';
import 'doc_request_paths.dart';
import 'doc_request_presets.dart';
import 'doc_requests_repository.dart';
import 'image_file_pages.dart';
import 'picked_doc_file.dart';

/// So'rovga yuborilgan faylni ochish (ikkala tomon) va mijoz tanlagan faylni
/// yuborishdan oldin ko'rib chiqish.
///
/// Yuklash tartibi (2026-11-25, egasi: "advokat mijoz yuklagan faylni ocha olmayapti"): 1) o'z backendimiz
/// yo'li Bearer bilan ([docRequestFilePath]: `download_url`, keyin `file_url`); 2) imzolangan havola
/// (`POST /workspace/files/{id}/signed-url` → `relative_url`; id — fayldan yoki havoladagi `/workspace/files/{id}`).
/// Begona domen va shubhali yo'l — ochilmaydi; havola hech qachon brauzerda ochilmaydi. "Tekshirilmoqda" holati
/// to'smaydi (web ham ochadi).
///
/// PDF va Word — ilova ichidagi hujjat ko'ruvchisi ("Ulashish" bilan,
/// [FileOpener.open]); rasm — o'sha ko'ruvchida bitta varaq ([ImageFilePages]);
/// rasmni o'qib bo'lmasa va boshqa turlar — tizim ilovasida. Himoyalanmagan
/// (egasi qarori: hujjat namunasi emas, mijozning o'z hujjati).
abstract final class DocRequestOpener {
  /// Ochadi. null — ochildi; '' — aytadigan gap yo'q (qulf turibdi, bekor
  /// qilindi); boshqasi — ko'rsatiladigan matn.
  static Future<String?> open(
    BuildContext context,
    DocRequestsRepository repo,
    DocRequest request, {
    required bool seller,
  }) async {
    final l = AppLocalizations.of(context);
    final f = request.file;
    if (f == null) return l.docRequestsOpenFailed;
    // "Tekshirilmoqda" — to'smaydi (web ham ochadi; holat yangilanmay qolishi mumkin): backend rad etsa — sababi.
    if (f.scan == DocScanState.blocked) return l.docRequestsFileBlocked;
    if (AppLockTrip.blocking) return '';
    final title = DocRequestPresets.display(l, request.title);
    final urls = [f.downloadUrl, f.fileUrl];
    final candidates = <String>{for (final u in urls) ?docRequestFilePath(u)};
    DownloadedFile? file;
    Object? lastError;
    bool offline() {
      final e = lastError;
      return e is ApiError && (e.isNetwork || e.isAborted);
    }

    // 1) O'z backendimiz — Bearer bilan.
    for (final path in candidates) {
      try {
        file = await repo.download(path);
        break;
      } catch (e) {
        lastError = e;
        if (offline()) break;
      }
    }
    // 2) Imzolangan havola (`POST /workspace/files/{id}/signed-url`): id — fayldan yoki havoladan.
    final fileId = f.id.isNotEmpty
        ? f.id
        : urls.map(docRequestFileIdOf).firstWhere((x) => x.isNotEmpty, orElse: () => '');
    if (file == null && seller && fileId.isNotEmpty && !offline()) {
      try {
        file = await repo.downloadSigned(fileId);
      } catch (e) {
        lastError = e;
      }
    }
    if (!context.mounted) return '';
    if (file == null) {
      if (lastError == null) return l.docRequestsOpenFailed;
      return docRequestErrorOf(l, lastError, op: DocRequestOp.open) ?? l.docRequestsOpenFailed;
    }
    if (AppLockTrip.blocking) return '';
    final name = f.fileName.isNotEmpty ? f.fileName : '$title${_extOfMime(f.mimeType)}';
    final named = DownloadedFile(
      bytes: file.bytes,
      fileName: file.fileName.isNotEmpty ? file.fileName : name,
      contentType: file.contentType ?? (f.mimeType.isEmpty ? null : f.mimeType),
    );
    return _show(context, named, title: title, fallbackName: name);
  }

  /// Mijoz tanlagan faylni (hali yuborilmagan) ko'rsatadi: rasm va PDF/Word —
  /// ko'ruvchida, boshqasi — tizim ilovasida. null — ochildi.
  static Future<String?> preview(BuildContext context, PickedDocFile picked, {required String title}) async {
    final l = AppLocalizations.of(context);
    if (AppLockTrip.blocking) return '';
    final Uint8List bytes;
    try {
      bytes = await File(picked.path).readAsBytes();
    } catch (_) {
      return context.mounted ? l.docRequestsErrBroken : '';
    }
    if (!context.mounted) return '';
    return _show(
      context,
      DownloadedFile(bytes: bytes, fileName: picked.name),
      title: title,
      fallbackName: picked.name,
    );
  }

  static Future<String?> _show(
    BuildContext context,
    DownloadedFile file, {
    required String title,
    required String fallbackName,
  }) async {
    final l = AppLocalizations.of(context);
    if (isImage(file)) {
      final bytes = file.bytes is Uint8List ? file.bytes as Uint8List : Uint8List.fromList(file.bytes);
      ImageFilePages? pages;
      try {
        pages = await ImageFilePages.decode(bytes);
      } catch (_) {
        pages = null;
      }
      if (!context.mounted) return '';
      if (pages != null) {
        if (AppLockTrip.blocking) return '';
        unawaited(
          openDocViewer(
            context,
            DocViewerArgs(
              title: title,
              subtitle: l.docRequestsPhoto,
              source: DocSource.load(() async => DocSource.pages(await ImageFilePages.decode(bytes))),
              actions: [
                DocViewerAction(
                  label: l.docFilesShare,
                  icon: AppIcons.share,
                  exports: true,
                  onPressed: (viewer) => unawaited(_share(viewer, file, fallbackName)),
                ),
              ],
            ),
          ),
        );
        return null;
      }
    }
    final ok = await FileOpener.open(file, fallbackName: fallbackName);
    if (ok) return null;
    return AppLockTrip.blocking ? '' : l.docRequestsOpenFailed;
  }

  static Future<void> _share(BuildContext context, DownloadedFile file, String fallbackName) async {
    var ok = false;
    try {
      ok = await FileOpener.share(file, fallbackName: fallbackName);
    } catch (_) {
      ok = false;
    }
    if (!ok && context.mounted) showSnack(context, AppLocalizations.of(context).docFilesShareFailed);
  }

  /// Rasmmi: fayl boshidagi belgi (JPEG, PNG, WebP), bo'lmasa MIME turi yoki kengaytma.
  static bool isImage(DownloadedFile file) {
    final b = file.bytes;
    bool at(int i, int v) => b.length > i && b[i] == v;
    if (at(0, 0xFF) && at(1, 0xD8) && at(2, 0xFF)) return true;
    if (at(0, 0x89) && at(1, 0x50) && at(2, 0x4E) && at(3, 0x47)) return true;
    if (at(0, 0x52) && at(1, 0x49) && at(2, 0x46) && at(3, 0x46) && at(8, 0x57) && at(9, 0x45) && at(10, 0x42)) {
      return true;
    }
    if (b.length >= 4 && (at(0, 0x25) || at(0, 0x50) || at(0, 0xD0))) return false; // %PDF, ZIP (DOCX), OLE
    final mime = (file.contentType ?? '').toLowerCase();
    if (mime.startsWith('image/jpeg') || mime.startsWith('image/png') || mime.startsWith('image/webp')) return true;
    final n = file.fileName.toLowerCase();
    return n.endsWith('.jpg') || n.endsWith('.jpeg') || n.endsWith('.png') || n.endsWith('.webp');
  }

  static String _extOfMime(String mime) => switch (mime.split(';').first.trim().toLowerCase()) {
    'application/pdf' => '.pdf',
    'image/jpeg' => '.jpg',
    'image/png' => '.png',
    'image/webp' => '.webp',
    'application/vnd.openxmlformats-officedocument.wordprocessingml.document' => '.docx',
    'application/msword' => '.doc',
    _ => '',
  };
}
