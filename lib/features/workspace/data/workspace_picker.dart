import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/doc_requests/doc_picker.dart';
import 'package:tezkor_himoya_app/core/doc_requests/picked_doc_file.dart';
import 'package:tezkor_himoya_app/core/security/app_lock_trip.dart';
import 'package:tezkor_himoya_app/core/utils/file_opener.dart';

import 'package:tezkor_himoya_app/features/workspace/data/models/workspace_file.dart';

/// Ish fayllariga nima qo'shiladi: skaner (bitta PDF — mavjud
/// [docPickerProvider] orqali), galereyadan bir nechta rasm, fayllardan bir
/// nechta fayl. Tizim oynalari ilova qulfi turganda ochilmaydi
/// ([AppLockTrip.blocking]); ochilishidan oldin "safar" belgilanadi —
/// qaytganda ilova qulflanmaydi.
///
/// Testlarda [workspacePickerProvider] soxtasi bilan almashtiriladi.
abstract class WorkspacePicker {
  /// Skaner bormi (iPhone — VisionKit; Android — ML Kit va Play xizmatlari).
  Future<bool> scannerAvailable();

  /// Kamera bilan skanerlash → bitta PDF (`<title>.pdf`). null — bekor qilindi.
  /// Kamera ruxsati yo'q va h.k. — `DocScanException`.
  Future<PickedDocFile?> scan({required String title});

  /// Galereyadan bir yoki bir nechta rasm (bo'sh — bekor qilindi).
  Future<List<PickedDocFile>> gallery();

  /// Fayllardan bir yoki bir nechta fayl ([extensions] — nuqtasiz).
  Future<List<PickedDocFile>> files({required List<String> extensions});

  /// Vaqtinchalik nusxani o'chiradi (faqat ilovaning vaqtinchalik papkasida).
  Future<void> discard(PickedDocFile file);
}

final workspacePickerProvider = Provider<WorkspacePicker>((ref) => SystemWorkspacePicker(ref.watch(docPickerProvider)));

/// Haqiqiy telefon: skaner — [DocPicker], rasm va fayllar — `file_picker` (bir nechta).
class SystemWorkspacePicker implements WorkspacePicker {
  SystemWorkspacePicker(this._doc);

  final DocPicker _doc;

  @override
  Future<bool> scannerAvailable() => _doc.scannerAvailable();

  @override
  Future<PickedDocFile?> scan({required String title}) => _doc.scan(title: title);

  @override
  Future<List<PickedDocFile>> gallery() async {
    if (AppLockTrip.blocking) return const [];
    AppLockTrip.expectReturn();
    // iPhone: HEIC suratlar mos (JPEG) ko'rinishda keladi — bu rejim siqish
    // bilan birga ishlamaydi. Android'da surat 85 sifat bilan siqiladi.
    final android = Platform.isAndroid;
    final picked = await FilePicker.pickFiles(
      type: FileType.image,
      compressionQuality: android ? 85 : 0,
      darwinOptions: android
          ? const DarwinOptions()
          : const DarwinOptions(assetRepresentationMode: DarwinAssetRepresentationMode.compatible),
    );
    return _toPicked(picked, DocPickSource.gallery);
  }

  @override
  Future<List<PickedDocFile>> files({required List<String> extensions}) async {
    if (AppLockTrip.blocking) return const [];
    AppLockTrip.expectReturn();
    final picked = await FilePicker.pickFiles(type: FileType.custom, allowedExtensions: extensions);
    return _toPicked(picked, DocPickSource.files);
  }

  @override
  Future<void> discard(PickedDocFile file) => _doc.discard(file);

  static Future<List<PickedDocFile>> _toPicked(List<PlatformFile> picked, DocPickSource source) async {
    final out = <PickedDocFile>[];
    for (final f in picked) {
      final path = f.path;
      if (path == null) continue;
      final ext = WorkspaceFile.extensionOf(f.name).isEmpty
          ? WorkspaceFile.extensionOf(path)
          : WorkspaceFile.extensionOf(f.name);
      final fallback = ext.isEmpty ? 'file' : 'file.$ext';
      var size = f.lengthSync() ?? 0;
      try {
        size = await File(path).length();
      } catch (_) {}
      out.add(
        PickedDocFile(
          path: path,
          name: FileOpener.safeName(f.name, fallback: fallback),
          size: size,
          source: source,
        ),
      );
    }
    return out;
  }
}
