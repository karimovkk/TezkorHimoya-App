import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import 'package:tezkor_himoya_app/core/security/app_lock_trip.dart';
import 'package:tezkor_himoya_app/core/utils/file_opener.dart';

import 'doc_scanner.dart';
import 'picked_doc_file.dart';

/// Faylni qayerdan olish: skaner, galereya, fayllar. Tizim oynalari (skaner,
/// galereya, fayl tanlagich) ilova qulfi turganda ochilmaydi
/// ([AppLockTrip.blocking]) va ochilishidan oldin "safar" belgilanadi
/// ([AppLockTrip.expectReturn]) — qaytganda ilova qulflanmaydi.
///
/// Testlarda [docPickerProvider] soxtasi bilan almashtiriladi.
abstract class DocPicker {
  /// Skaner bormi (iPhone — VisionKit; Android — ML Kit va Play xizmatlari).
  Future<bool> scannerAvailable();

  /// Kamera bilan skanerlash → bitta PDF (`<hujjat nomi>.pdf`). null — bekor qilindi.
  Future<PickedDocFile?> scan({required String title});

  /// Galereyadan bitta rasm → `<hujjat nomi>.jpg` (iPhone'da HEIC ham JPEG bo'lib keladi).
  Future<PickedDocFile?> gallery({required String title});

  /// Fayllardan bitta fayl ([extensions] — nuqtasiz) — asl nomi bilan.
  Future<PickedDocFile?> files({required List<String> extensions});

  /// Vaqtinchalik nusxani o'chiradi (faqat ilovaning vaqtinchalik papkasida).
  Future<void> discard(PickedDocFile file);
}

final docPickerProvider = Provider<DocPicker>((ref) => SystemDocPicker(DocScanner.instance));

/// Haqiqiy telefon: VisionKit / ML Kit skaneri va `file_picker`.
class SystemDocPicker implements DocPicker {
  SystemDocPicker(this._scanner);

  final DocScanner _scanner;

  @override
  Future<bool> scannerAvailable() => _scanner.isAvailable();

  @override
  Future<PickedDocFile?> scan({required String title}) async {
    if (AppLockTrip.blocking) return null;
    AppLockTrip.expectReturn();
    final r = await _scanner.scan(maxPages: 20, quality: 0.7);
    if (r == null) return null;
    final f = File(r.path);
    return PickedDocFile(
      path: r.path,
      name: uploadName(title, 'pdf'),
      size: await f.length(),
      source: DocPickSource.scan,
      pages: r.pages,
    );
  }

  @override
  Future<PickedDocFile?> gallery({required String title}) async {
    if (AppLockTrip.blocking) return null;
    AppLockTrip.expectReturn();
    // iPhone: HEIC kabi suratlar mos (JPEG) ko'rinishda keladi — bu rejim
    // siqish bilan birga ishlamaydi (`DarwinOptions.validate`). Android'da
    // surat 85 sifat bilan siqiladi.
    final android = Platform.isAndroid;
    final f = await FilePicker.pickFile(
      type: FileType.image,
      compressionQuality: android ? 85 : 0,
      darwinOptions: android
          ? const DarwinOptions()
          : const DarwinOptions(assetRepresentationMode: DarwinAssetRepresentationMode.compatible),
    );
    final path = f?.path;
    if (f == null || path == null) return null;
    final ext = _extOf(f.name).isEmpty ? _extOf(path) : _extOf(f.name);
    return PickedDocFile(
      path: path,
      name: uploadName(title, ext == 'jpeg' ? 'jpg' : ext),
      size: await File(path).length(),
      source: DocPickSource.gallery,
    );
  }

  @override
  Future<PickedDocFile?> files({required List<String> extensions}) async {
    if (AppLockTrip.blocking) return null;
    AppLockTrip.expectReturn();
    final f = await FilePicker.pickFile(type: FileType.custom, allowedExtensions: extensions);
    final path = f?.path;
    if (f == null || path == null) return null;
    return PickedDocFile(
      path: path,
      name: FileOpener.safeName(f.name, fallback: 'document.${_extOf(path)}'),
      size: await File(path).length(),
      source: DocPickSource.files,
    );
  }

  @override
  Future<void> discard(PickedDocFile file) => discardTemp(file.path);

  /// Faylni o'chiradi — faqat ilovaning vaqtinchalik papkasida bo'lsa (skan
  /// natijasi, tanlagich nusxasi). Boshqa joydagi fayl (masalan, Android'da
  /// asl fayl) — tegilmaydi. Skan papkasi (`doc_scans/<uuid>/`) ham o'chadi.
  ///
  /// iPhone'da ikkita vaqtinchalik joy bor: `getTemporaryDirectory()` —
  /// `Library/Caches`, skaner va fayl tanlagich esa `tmp/` ga
  /// (`NSTemporaryDirectory`, Dart'da `Directory.systemTemp`) yozadi — ikkalasi
  /// ham hisobga olinadi (avval faqat birinchisi tekshirilardi va iPhone'da skan
  /// PDF'i hamda galereya nusxalari o'chmay qolardi).
  static Future<void> discardTemp(String path) async {
    try {
      final f = File(path);
      if (!f.existsSync()) return;
      final real = f.resolveSymbolicLinksSync();
      final roots = await tempRoots();
      if (!roots.any((root) => real.startsWith('$root${Platform.pathSeparator}'))) return;
      await f.delete();
      final parent = f.parent;
      if (parent.parent.path.endsWith('${Platform.pathSeparator}doc_scans') && parent.listSync().isEmpty) {
        await parent.delete();
      }
    } catch (_) {
      // Vaqtinchalik papkani tizim o'zi ham tozalaydi.
    }
  }

  /// Ilovaning vaqtinchalik papkalari (havolalar ochilgan): `getTemporaryDirectory()`
  /// va iPhone'da ilovaning `tmp/` papkasi (`Directory.systemTemp` = `NSTemporaryDirectory`).
  /// Android'da hammasi `getTemporaryDirectory()` (`cacheDir`) ichida.
  static Future<List<String>> tempRoots({bool? ios}) async {
    final out = <String>[];
    for (final get in [getTemporaryDirectory, if (ios ?? Platform.isIOS) () async => Directory.systemTemp]) {
      try {
        final dir = await get();
        if (dir.existsSync()) out.add(dir.resolveSymbolicLinksSync());
      } catch (_) {}
    }
    return out;
  }

  /// Advokat ko'radigan nom: hujjat nomi + kengaytma, xavfsiz belgilar bilan.
  static String uploadName(String title, String ext) {
    final base = title.trim().isEmpty ? 'document' : title.trim();
    final e = ext.isEmpty ? '' : '.$ext';
    return FileOpener.safeName('$base$e', fallback: 'document$e');
  }

  static String _extOf(String name) {
    final n = name.toLowerCase();
    final slash = n.lastIndexOf(RegExp(r'[\\/]'));
    final dot = n.lastIndexOf('.');
    return dot <= slash + 1 || dot == n.length - 1 ? '' : n.substring(dot + 1);
  }
}
