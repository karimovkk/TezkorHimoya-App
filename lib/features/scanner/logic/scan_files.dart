import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_client.dart' show DownloadedFile;
import 'package:tezkor_himoya_app/core/router/navigator_keys.dart';
import 'package:tezkor_himoya_app/core/security/app_lock_trip.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/file_opener.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_viewer.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/files/doc_files.dart';

/// Skan fayllari bilan amallar: PDF'ni ko'rish (ilova ichidagi ko'ruvchi) va
/// ulashish, vaqtinchalik fayllar (skaner varaqlari, ko'rish uchun PDF).
/// Testlarda soxtasi bilan almashtiriladi ([scanFilesProvider]).
///
/// Vaqtinchalik varaqlar — faqat ilovaning vaqtinchalik papkasidagi
/// `scan_pages/` ichida o'chiriladi (boshqa joydagi faylga tegilmaydi).
/// Ilova yopilib qolib, o'chirilmay qolgan eski skaner papkalari (pasport
/// skani bo'lishi mumkin) navbatdagi skanda tozalanadi ([sweepStale]).
class ScanFiles {
  const ScanFiles();

  /// Shundan eski skaner papkalari egasiz hisoblanadi.
  static const staleAfter = Duration(hours: 6);

  @visibleForTesting
  static Future<Directory> Function() tempDirectory = getTemporaryDirectory;

  /// PDF'ni ilova ichidagi ko'ruvchida ochadi (pastda "Ulashish"). Ilova
  /// qulfi turganda yoki fayl o'qilmasa — false.
  Future<bool> view(String path, {required String title, required String fileName}) async {
    if (AppLockTrip.blocking) return false;
    final List<int> bytes;
    try {
      bytes = await File(path).readAsBytes();
    } catch (_) {
      return false;
    }
    final context = rootNavigatorKey.currentContext;
    if (context == null || !context.mounted || AppLockTrip.blocking) return false;
    final l = AppLocalizations.of(context);
    final file = DownloadedFile(bytes: bytes, fileName: fileName, contentType: 'application/pdf');
    final args = DocFileViewer.argsOf(
      l,
      file,
      title: title,
      actions: [
        DocViewerAction(
          label: l.scannerShare,
          icon: AppIcons.share,
          exports: true,
          onPressed: (viewer) => unawaited(_shareFrom(viewer, path, fileName)),
        ),
      ],
    );
    unawaited(openDocViewer(context, args));
    return true;
  }

  Future<void> _shareFrom(BuildContext context, String path, String fileName) async {
    final ok = await share(path, fileName: fileName);
    if (!ok && context.mounted) showSnack(context, AppLocalizations.of(context).docFilesShareFailed);
  }

  /// Ulashish oynasi ("Fayllarga saqlash", Telegram …). Ochilmasa — false.
  Future<bool> share(String path, {required String fileName}) async {
    try {
      return await FileOpener.sharePath(path, name: fileName, mime: 'application/pdf');
    } catch (_) {
      return false;
    }
  }

  /// Ko'rish va ulashish uchun PDF papkasi (vaqtinchalik, o'z papkasida).
  Future<Directory> newPreviewDir() => _newDir('scan_preview');

  /// Tahrirlangan sahifalar (kesish, filtr) papkasi — skaner varaqlari bilan bir
  /// joyda (`scan_pages/`): [discardPages] va [sweepStale] ularni ham tozalaydi.
  Future<Directory> newWorkDir() => _newDir('scan_pages');

  /// Rasm (JPG) sifatida ulashish papkasi (`scan_share/`): iPhone'da oyna
  /// yopilishi bilan, Android'da [sweepStale] da o'chadi (qabul qiluvchi ilova
  /// faylni keyinroq o'qishi mumkin).
  Future<Directory> newShareDir() => _newDir('scan_share');

  Future<Directory> _newDir(String folder) async {
    final root = Directory('${(await tempDirectory()).path}/$folder');
    final rnd = math.Random.secure();
    final name = List.generate(8, (_) => rnd.nextInt(256).toRadixString(16).padLeft(2, '0')).join();
    final dir = Directory('${root.path}/$name');
    await dir.create(recursive: true);
    return dir;
  }

  /// Faylni nusxalaydi (ulashish uchun nomi bilan). Bo'lmasa — false.
  Future<bool> copy(String from, String to) async {
    try {
      await File(from).copy(to);
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Bir nechta rasmni (JPG) ulashish oynasida ochadi. Ilova qulfi turganda
  /// yoki oyna ochilmasa — false. [dir] — ularning papkasi (iPhone'da oyna
  /// yopilishi bilan o'chiriladi).
  Future<bool> shareImages(List<String> paths, {required Directory dir}) async {
    if (paths.isEmpty || AppLockTrip.blocking) {
      await _dropShareDir(dir);
      return false;
    }
    AppLockTrip.expectReturn();
    try {
      final r = await SharePlus.instance.share(
        ShareParams(files: [for (final p in paths) XFile(p, mimeType: 'image/jpeg')]),
      );
      return r.status != ShareResultStatus.unavailable;
    } catch (_) {
      return false;
    } finally {
      if (Platform.isIOS) await _dropShareDir(dir);
    }
  }

  /// Matnni (sahifadan o'qilgan) ulashish oynasida ochadi. Ochilmasa — false.
  Future<bool> shareText(String text) async {
    if (text.isEmpty || AppLockTrip.blocking) return false;
    AppLockTrip.expectReturn();
    try {
      final r = await SharePlus.instance.share(ShareParams(text: text));
      return r.status != ShareResultStatus.unavailable;
    } catch (_) {
      return false;
    }
  }

  Future<void> _dropShareDir(Directory dir) async {
    try {
      if (!await _inTemp(dir.path, 'scan_share')) return;
      if (await dir.exists()) await dir.delete(recursive: true);
    } catch (_) {}
  }

  /// Papkani o'chiradi (faqat vaqtinchalik `scan_preview/` ichida).
  Future<void> dropPreviewDir(Directory dir) async {
    try {
      if (!await _inTemp(dir.path, 'scan_preview')) return;
      if (await dir.exists()) await dir.delete(recursive: true);
    } catch (_) {}
  }

  /// Skaner varaqlarini o'chiradi (faqat vaqtinchalik `scan_pages/` ichida);
  /// bo'shab qolgan papkasi ham.
  Future<void> discardPages(Iterable<String> paths) async {
    final dirs = <String>{};
    for (final p in paths) {
      try {
        final f = File(p);
        if (!await f.exists() || !await _inTemp(p, 'scan_pages')) continue;
        await f.delete();
        dirs.add(f.parent.path);
      } catch (_) {
        // Vaqtinchalik papkani tizim ham tozalaydi.
      }
    }
    for (final d in dirs) {
      try {
        final dir = Directory(d);
        if (await dir.exists() && await dir.list().isEmpty) await dir.delete();
      } catch (_) {}
    }
  }

  /// Eski (ilova yopilib qolgan) skaner papkalari: `scan_pages/`, `scan_preview/`,
  /// `scan_share/` va "Mijozdan hujjat so'rash" skanlari (`doc_scans/`) — [staleAfter] dan
  /// eski bo'lsa o'chiriladi. [keep] — hozir ishlatilayotgan varaqlar.
  Future<void> sweepStale({Set<String> keep = const {}, DateTime? now}) async {
    try {
      final limit = (now ?? DateTime.now()).subtract(staleAfter);
      final keepDirs = {for (final p in keep) _real(File(p).parent.path)};
      for (final tmp in await _roots()) {
        for (final name in const ['scan_pages', 'scan_preview', 'scan_share', 'doc_scans']) {
          final root = Directory('$tmp/$name');
          if (!await root.exists()) continue;
          await for (final e in root.list(followLinks: false)) {
            if (e is! Directory || keepDirs.contains(_real(e.path))) continue;
            if ((await e.stat()).modified.isBefore(limit)) await e.delete(recursive: true);
          }
        }
      }
    } catch (_) {}
  }

  /// Vaqtinchalik ildizlar: `getTemporaryDirectory()` (iPhone'da `Library/Caches`)
  /// va iPhone'da `tmp/` (native skaner shu yerga yozadi) — havolalar ochilgan.
  static Future<List<String>> _roots() async {
    final out = <String>[];
    try {
      out.add((await tempDirectory()).resolveSymbolicLinksSync());
    } catch (_) {}
    if (Platform.isIOS) {
      try {
        out.add(Directory.systemTemp.resolveSymbolicLinksSync());
      } catch (_) {}
    }
    return out;
  }

  static String _real(String path) {
    try {
      return Directory(path).resolveSymbolicLinksSync();
    } catch (_) {
      return path;
    }
  }

  /// [path] ilovaning vaqtinchalik papkalaridan biridagi [folder] ichidami (havolalar ochilib).
  static Future<bool> _inTemp(String path, String folder) async {
    try {
      final entity = FileSystemEntity.isDirectorySync(path) ? Directory(path) : File(path);
      final real = entity.resolveSymbolicLinksSync();
      final sep = Platform.pathSeparator;
      return (await _roots()).any((root) => real.startsWith('$root$sep$folder$sep'));
    } catch (_) {
      return false;
    }
  }
}

final scanFilesProvider = Provider<ScanFiles>((ref) => const ScanFiles());
