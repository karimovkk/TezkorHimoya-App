import 'dart:async';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/doc_requests/doc_request.dart' show DocScanState;
import 'package:tezkor_himoya_app/core/doc_requests/doc_request_paths.dart';
import 'package:tezkor_himoya_app/core/doc_requests/image_file_pages.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/security/app_lock_trip.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/error_text.dart';
import 'package:tezkor_himoya_app/core/utils/file_opener.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_viewer.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/files/doc_files.dart';

import 'package:tezkor_himoya_app/features/workspace/data/models/workspace_file.dart';
import 'package:tezkor_himoya_app/features/workspace/data/workspace_repository.dart';

/// Ish faylini ochish va ulashish.
///
/// Fayl faqat o'z backendimizdan va Bearer bilan yuklanadi: avval imzolangan
/// havola (`POST /workspace/files/{id}/signed-url` → `relative_url`), u yo'q
/// bo'lsa — faylning `download_url`/`file_url` i; har biri
/// [docRequestFilePath] dan o'tadi (begona domen, `..`, kodlangan o'tish —
/// rad etiladi). Havola hech qachon brauzerda ochilmaydi.
///
/// PDF va Word — ilova ichidagi hujjat ko'ruvchisi ("Ulashish" bilan,
/// [FileOpener.open]); rasm — o'sha ko'ruvchida bitta varaq; qolganlari —
/// tizim ilovasida. Ilova qulfi turganda hech narsa ochilmaydi.
abstract final class WsFileOpener {
  /// Ochadi. null — ochildi; '' — aytadigan gap yo'q (qulf, bekor); boshqasi — xabar.
  static Future<String?> open(BuildContext context, WorkspaceRepository repo, WorkspaceFile f) async {
    final l = AppLocalizations.of(context);
    final blocked = _blocked(l, f);
    if (blocked != null) return blocked;
    if (AppLockTrip.blocking) return '';
    final DownloadedFile file;
    try {
      file = await fetch(repo, f);
    } catch (e) {
      if (!context.mounted) return '';
      return _failText(context, l.workspaceOpenFailed, e);
    }
    if (!context.mounted || AppLockTrip.blocking) return '';
    return _show(context, file, f);
  }

  /// Ulashish oynasi ("Fayllarga saqlash", Telegram …). null — ochildi.
  static Future<String?> share(BuildContext context, WorkspaceRepository repo, WorkspaceFile f) async {
    final l = AppLocalizations.of(context);
    final blocked = _blocked(l, f);
    if (blocked != null) return blocked;
    if (AppLockTrip.blocking) return '';
    try {
      final file = await fetch(repo, f);
      if (!context.mounted || AppLockTrip.blocking) return '';
      final ok = await FileOpener.share(file, fallbackName: _name(f));
      return ok ? null : (AppLockTrip.blocking ? '' : l.workspaceShareFailed);
    } catch (e) {
      if (!context.mounted) return '';
      return _failText(context, l.workspaceShareFailed, e);
    }
  }

  /// Versiya faylini ochadi ([url] — versiyaning `download_url` yoki `file_url`).
  static Future<String?> openUrl(
    BuildContext context,
    WorkspaceRepository repo, {
    required List<String> urls,
    required String name,
  }) async {
    final l = AppLocalizations.of(context);
    if (AppLockTrip.blocking) return '';
    Object? lastError;
    for (final url in urls) {
      final path = docRequestFilePath(url);
      if (path == null) continue;
      try {
        final file = await repo.download(path);
        if (!context.mounted || AppLockTrip.blocking) return '';
        final named = DownloadedFile(
          bytes: file.bytes,
          fileName: name.isNotEmpty ? name : file.fileName,
          contentType: file.contentType,
        );
        return await _show(
          context,
          named,
          WorkspaceFile(id: '', fileName: named.fileName, extension: WorkspaceFile.extensionOf(named.fileName)),
        );
      } catch (e) {
        lastError = e;
        if (e is ApiError && (e.isNetwork || e.isAborted)) break;
      }
    }
    if (!context.mounted) return '';
    return lastError == null ? l.workspaceOpenFailed : _failText(context, l.workspaceOpenFailed, lastError);
  }

  /// Faylni yuklab oladi: imzolangan havola, bo'lmasa faylning o'z havolalari.
  static Future<DownloadedFile> fetch(WorkspaceRepository repo, WorkspaceFile f) async {
    Object? lastError;
    try {
      final signed = await repo.downloadSigned(f.id);
      if (signed != null) return _named(signed, f);
    } catch (e) {
      // Internet yo'q, bekor qilindi yoki ruxsat yo'q — boshqa havola ham yordam bermaydi.
      if (e is ApiError && (e.isNetwork || e.isAborted || e.status == 403)) rethrow;
      lastError = e;
    }
    for (final url in {f.downloadUrl, f.fileUrl}) {
      final path = docRequestFilePath(url);
      if (path == null) continue;
      try {
        return _named(await repo.download(path), f);
      } catch (e) {
        if (e is ApiError && (e.isNetwork || e.isAborted)) rethrow;
        lastError = e;
      }
    }
    throw lastError ?? ApiError(404, message: 'Not Found');
  }

  static String? _blocked(AppLocalizations l, WorkspaceFile f) => switch (f.scan) {
    DocScanState.pending => l.workspaceScanPendingOpen,
    DocScanState.blocked => l.workspaceScanBlockedOpen,
    _ => null,
  };

  static String _name(WorkspaceFile f) =>
      FileOpener.safeName(f.fileName, fallback: f.extension.isEmpty ? 'file' : 'file.${f.extension}');

  /// Ekrandagi nom (foydalanuvchi o'zgartirgan bo'lishi mumkin) — saqlash va ulashishda ham shu.
  static DownloadedFile _named(DownloadedFile file, WorkspaceFile f) => DownloadedFile(
    bytes: file.bytes,
    fileName: f.fileName.isNotEmpty ? _name(f) : file.fileName,
    contentType: file.contentType ?? (f.mimeType.isEmpty ? null : f.mimeType),
  );

  static String _failText(BuildContext context, String lead, Object e) {
    if (e is ApiError && e.isAborted) return '';
    final reason = errorText(context, e);
    return reason.isEmpty ? lead : '$lead. $reason';
  }

  static Future<String?> _show(BuildContext context, DownloadedFile file, WorkspaceFile f) async {
    final l = AppLocalizations.of(context);
    if (_isImage(file, f)) {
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
              title: f.fileName.isEmpty ? file.fileName : f.fileName,
              subtitle: f.typeLabel.isEmpty ? null : f.typeLabel,
              source: DocSource.load(() async => DocSource.pages(await ImageFilePages.decode(bytes))),
              actions: [
                DocViewerAction(
                  label: l.workspaceMenuShare,
                  icon: AppIcons.share,
                  exports: true,
                  onPressed: (viewer) => unawaited(_shareFrom(viewer, file)),
                ),
              ],
            ),
          ),
        );
        return null;
      }
    }
    // PDF va Word — ko'ruvchida, sarlavhada asl nom (diskdagi nusxa nomi xavfsiz belgilar bilan).
    final kind = DocFileViewer.kindOf(file, fallbackName: file.fileName);
    if (kind.viewable) {
      if (AppLockTrip.blocking) return '';
      unawaited(
        openDocViewer(
          context,
          DocFileViewer.argsOf(
            l,
            file,
            kind: kind,
            fallbackName: file.fileName,
            title: f.fileName.isEmpty ? null : f.fileName,
            actions: [
              DocViewerAction(
                label: l.workspaceMenuShare,
                icon: AppIcons.share,
                exports: true,
                onPressed: (viewer) => unawaited(_shareFrom(viewer, file)),
              ),
            ],
          ),
        ),
      );
      return null;
    }
    // Qolganlari (jadval, audio, arxiv …) — tizim ilovasida.
    final ok = await FileOpener.open(file, fallbackName: file.fileName);
    if (ok) return null;
    return AppLockTrip.blocking ? '' : l.workspaceOpenFailed;
  }

  static Future<void> _shareFrom(BuildContext context, DownloadedFile file) async {
    var ok = false;
    try {
      ok = await FileOpener.share(file, fallbackName: file.fileName);
    } catch (_) {
      ok = false;
    }
    if (!ok && context.mounted) showSnack(context, AppLocalizations.of(context).workspaceShareFailed);
  }

  /// Rasmmi: fayl boshidagi belgi (JPEG, PNG, WebP, GIF), bo'lmasa fayl turi.
  static bool _isImage(DownloadedFile file, WorkspaceFile f) {
    final b = file.bytes;
    bool at(int i, int v) => b.length > i && b[i] == v;
    if (at(0, 0xFF) && at(1, 0xD8) && at(2, 0xFF)) return true;
    if (at(0, 0x89) && at(1, 0x50) && at(2, 0x4E) && at(3, 0x47)) return true;
    if (at(0, 0x47) && at(1, 0x49) && at(2, 0x46)) return true;
    if (at(0, 0x52) && at(1, 0x49) && at(2, 0x46) && at(3, 0x46) && at(8, 0x57) && at(9, 0x45) && at(10, 0x42)) {
      return true;
    }
    if (b.length >= 4 && (at(0, 0x25) || at(0, 0x50) || at(0, 0xD0))) return false; // %PDF, ZIP (DOCX), OLE
    return f.kind == WorkspaceFileKind.image;
  }
}
