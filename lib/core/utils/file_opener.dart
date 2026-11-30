import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../l10n/gen/app_localizations.dart';
import '../network/api_client.dart';
import '../router/navigator_keys.dart';
import '../security/app_lock_trip.dart';
import '../theme/app_icons.dart';
import '../widgets/dialogs.dart';
import '../widgets/doc_viewer/doc_viewer.dart';
import '../widgets/doc_viewer/files/doc_files.dart';

/// Bearer token bilan yuklangan faylni ochadi: PDF va Word (DOCX) — ilova
/// ichidagi hujjat ko'ruvchisida, asl ko'rinishda (2026-11-20); qolganlari
/// (rasm, audio, eski `.doc` …) — vaqtinchalik papkaga saqlab, tizim ilovasida.
///
/// Vaqtinchalik nusxalar (tizim ilovasi va ulashish uchun) har biri alohida
/// papkada; ulashilgani iOS'da oyna yopilishi bilan o'chiriladi, qolganlari —
/// bir soatdan keyin, navbatdagi fayl amalida (Android'da qabul qiluvchi
/// ilova faylni keyinroq o'qishi mumkin). Shaxsiy hujjatlar telefonda qolib ketmaydi.
abstract final class FileOpener {
  /// Fayl nomidagi xavfli belgilarni olib tashlaydi.
  static String safeName(String name, {String fallback = 'file'}) {
    final base = name.split(RegExp(r'[\\/]')).last.trim();
    final cleaned = base.replaceAll(RegExp(r'[^\w.\- ()Ѐ-ӿ]'), '_');
    return cleaned.isEmpty || cleaned == '.' || cleaned == '..' ? fallback : cleaned;
  }

  /// Vaqtinchalik nusxa shuncha vaqtdan keyin o'chiriladi.
  static const keepFor = Duration(hours: 1);

  /// Faylni vaqtinchalik papkadagi o'z papkasiga saqlaydi va yo'lini qaytaradi
  /// (eskirgan nusxalar shu payt tozalanadi).
  static Future<File> save(DownloadedFile file, {String fallbackName = 'file'}) async {
    final root = Directory('${(await getTemporaryDirectory()).path}/downloads');
    await _sweep(root);
    final folder = Directory('${root.path}/${_randomName()}');
    await folder.create(recursive: true);
    final name = safeName(file.fileName.isNotEmpty ? file.fileName : fallbackName, fallback: fallbackName);
    final out = File('${folder.path}/$name');
    await out.writeAsBytes(file.bytes, flush: true);
    return out;
  }

  /// [root] dagi [keepFor] dan eski nusxalar (avvalgi versiyalardagi tekis
  /// fayllar ham). Xato — e'tiborsiz (keyingi safar).
  static Future<void> _sweep(Directory root) async {
    try {
      if (!root.existsSync()) return;
      final limit = DateTime.now().subtract(keepFor);
      await for (final e in root.list()) {
        if (e.statSync().modified.isBefore(limit)) await e.delete(recursive: true);
      }
    } catch (_) {}
  }

  static Future<void> _deleteFolderOf(File f) async {
    try {
      await f.parent.delete(recursive: true);
    } catch (_) {}
  }

  static final _random = math.Random.secure();

  static String _randomName() => List.generate(8, (_) => _random.nextInt(256).toRadixString(16).padLeft(2, '0')).join();

  /// Ochadi. Ochib bo'lmasa false.
  ///
  /// - PDF va DOCX (MIME turi, kengaytma yoki fayl boshidagi belgi bo'yicha) —
  ///   ilova ichidagi hujjat ko'ruvchisi (`DocViewerScreen`): nom, "PDF · 3 bet" /
  ///   "Word hujjati", pastda "Ulashish"; o'qib bo'lmasa — ko'ruvchining xato
  ///   holati va "Ulashish" (boshqa ilovada ochish uchun). Ko'ruvchi sahifasi
  ///   ochilishi bilan true (yopilishi kutilmaydi).
  /// - Qolganlari (va ildiz navigator hali yo'q bo'lsa) — tizim ilovasida.
  ///
  /// Ilova qulfi turganda (sekin yuklash qulfdan keyin tugasa ham) ochilmaydi —
  /// tizim ko'ruvchisi qulf ustida chiqib qolardi.
  static Future<bool> open(DownloadedFile file, {String fallbackName = 'file'}) async {
    if (AppLockTrip.blocking) return false;
    if (_openInViewer(file, fallbackName)) return true;
    final f = await save(file, fallbackName: fallbackName);
    if (AppLockTrip.blocking) {
      await _deleteFolderOf(f);
      return false;
    }
    // Tizim ilovasida ochiladi — qaytganda qulflanmaydi (ilova qulfi, safar).
    AppLockTrip.expectReturn();
    return systemOpen(f.path);
  }

  /// Faylni tizim ilovasida ochish (`OpenFilex`). Testlarda almashtiriladi:
  /// kompyuterda (macOS) `OpenFilex` faylni haqiqiy ilovada ochib yuboradi.
  @visibleForTesting
  static Future<bool> Function(String path) systemOpen = _openWithSystem;

  static Future<bool> _openWithSystem(String path) async => (await OpenFilex.open(path)).type == ResultType.done;

  /// Saqlab, tizimning ulashish oynasini ochadi ("Fayllarga saqlash" ham shu yerda).
  /// Ilova qulfi turganda ochilmaydi.
  static Future<bool> share(DownloadedFile file, {String fallbackName = 'file'}) async {
    if (AppLockTrip.blocking) return false;
    final f = await save(file, fallbackName: fallbackName);
    if (AppLockTrip.blocking) {
      await _deleteFolderOf(f);
      return false;
    }
    AppLockTrip.expectReturn();
    final ShareResult r;
    try {
      r = await SharePlus.instance.share(ShareParams(files: [XFile(f.path, mimeType: file.contentType)]));
    } finally {
      // iOS: oyna yopilganda tanlangan amal (saqlash, yuborish) tugagan — nusxa
      // darhol o'chiriladi. Android: qabul qiluvchi faylni keyinroq o'qishi
      // mumkin — nusxa [keepFor] dan keyin tozalanadi.
      if (Platform.isIOS) await _deleteFolderOf(f);
    }
    return r.status != ShareResultStatus.unavailable;
  }

  /// Diskdagi faylni (masalan, uchrashuv yozuvi — `RecordingsStore`) tizim
  /// ilovasida ochadi. Fayl xotiraga o'qilmaydi (yozuv 100 MB dan oshishi
  /// mumkin): vaqtinchalik papkadagi o'z papkasiga nusxa ([name] —
  /// ko'rinadigan nom), keyin `OpenFilex`. Fayl yo'q yoki ochadigan ilova
  /// topilmadi — false. Ilova qulfi turganda ochilmaydi (2026-11-21, 8-band).
  ///
  /// Bir manbaning nusxasi qayta ishlatiladi (har tinglashda katta fayl qayta
  /// nusxalanmaydi) va [dropPathCopies] da (ro'yxat yopilganda) o'chadi — 1
  /// soat kutmaydi: shaxsiy ovozning ortiqcha nusxasi telefonda qolmasin.
  static Future<bool> openPath(String path, {String name = ''}) async {
    if (AppLockTrip.blocking) return false;
    final key = '$path\u0000$name';
    var f = _pathCopies[key];
    if (f == null || !await f.exists()) {
      f = await _copyToTemp(path, name);
      if (f == null) return false;
      _pathCopies[key] = f;
    }
    if (AppLockTrip.blocking) {
      _pathCopies.remove(key);
      await _deleteFolderOf(f);
      return false;
    }
    AppLockTrip.expectReturn();
    return systemOpen(f.path);
  }

  /// [openPath] nusxalari (manba va nom → nusxa).
  static final _pathCopies = <String, File>{};

  /// [openPath] nusxalarini o'chiradi (masalan, "Uchrashuv yozuvlari"
  /// sahifasi yopilganda).
  static Future<void> dropPathCopies() async {
    final copies = _pathCopies.values.toList();
    _pathCopies.clear();
    for (final f in copies) {
      await _deleteFolderOf(f);
    }
  }

  /// Diskdagi faylni tushunarli nom ([name]) bilan ulashish oynasida ochadi
  /// ("Fayllarga saqlash", Telegram …). Nusxa — [share] dagidek: iOS'da oyna
  /// yopilishi bilan o'chadi, Android'da [keepFor] dan keyin. Ilova qulfi
  /// turganda ochilmaydi.
  static Future<bool> sharePath(String path, {String name = '', String? mime}) async {
    if (AppLockTrip.blocking) return false;
    final f = await _copyToTemp(path, name);
    if (f == null) return false;
    if (AppLockTrip.blocking) {
      await _deleteFolderOf(f);
      return false;
    }
    AppLockTrip.expectReturn();
    final ShareResult r;
    try {
      r = await SharePlus.instance.share(ShareParams(files: [XFile(f.path, mimeType: mime)]));
    } finally {
      if (Platform.isIOS) await _deleteFolderOf(f);
    }
    return r.status != ShareResultStatus.unavailable;
  }

  /// [path] dagi faylning vaqtinchalik nusxasi (o'z papkasida); fayl yo'q — null.
  static Future<File?> _copyToTemp(String path, String name) async {
    final src = File(path);
    if (path.isEmpty || !await src.exists()) return null;
    final root = Directory('${(await getTemporaryDirectory()).path}/downloads');
    await _sweep(root);
    final folder = Directory('${root.path}/${_randomName()}');
    await folder.create(recursive: true);
    final own = src.uri.pathSegments.last;
    final safe = safeName(name.isNotEmpty ? name : own, fallback: own.isNotEmpty ? own : 'file');
    try {
      return await src.copy('${folder.path}/$safe');
    } catch (_) {
      try {
        await folder.delete(recursive: true);
      } catch (_) {}
      return null;
    }
  }

  /// PDF/DOCX — ildiz navigatorida hujjat ko'ruvchisi; ochildi — true.
  static bool _openInViewer(DownloadedFile file, String fallbackName) {
    final kind = DocFileViewer.kindOf(file, fallbackName: fallbackName);
    if (!kind.viewable) return false;
    final context = rootNavigatorKey.currentContext;
    if (context == null || !context.mounted) return false;
    final l = Localizations.of<AppLocalizations>(context, AppLocalizations);
    if (l == null) return false;
    final args = DocFileViewer.argsOf(
      l,
      file,
      kind: kind,
      fallbackName: fallbackName,
      actions: [
        DocViewerAction(
          label: l.docFilesShare,
          icon: AppIcons.share,
          exports: true,
          onPressed: (viewer) => unawaited(_shareFrom(viewer, file, fallbackName)),
        ),
      ],
    );
    unawaited(openDocViewer(context, args));
    return true;
  }

  static Future<void> _shareFrom(BuildContext context, DownloadedFile file, String fallbackName) async {
    var ok = false;
    try {
      ok = await share(file, fallbackName: fallbackName);
    } catch (_) {
      ok = false;
    }
    if (!ok && context.mounted) showSnack(context, AppLocalizations.of(context).docFilesShareFailed);
  }
}
