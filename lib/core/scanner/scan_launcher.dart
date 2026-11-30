import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/doc_requests/doc_scanner.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/router/navigator_keys.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/scanner/scan_job.dart';
import 'package:tezkor_himoya_app/core/security/app_lock_trip.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/action_sheet.dart';

/// "Hujjatni skanerlash" (2026-11-21, egasi: "header qismiga kamera icon"):
/// sarlavhadagi kamera va "Skanerlarim"dagi tugma shu yerdan skanerni ochadi.
///
/// - Bir vaqtda bitta skaner (ikki marta bosish — e'tiborsiz); ilova qulfi
///   turganda ochilmaydi, ochilishidan oldin "safar" belgilanadi (qaytganda
///   qulflanmaydi).
/// - Kamera yopilishi bilan (native `captured`) ko'rib chiqish sahifasi
///   ([Routes.scanReview]) skelet bilan ochiladi, varaqlar keyin keladi
///   ([ScanJob], [scanJobProvider]); bekor qilinsa — hech narsa ochilmaydi.
/// - Xato: kamera ruxsati yo'q — pastdan oyna va "Sozlamalarni ochish";
///   qolganlari — qisqa xabar ([scanErrorText]); `unavailable` dan keyin
///   kamera belgisi yashiriladi.
/// - Rejimlar (2026-11-24, CamScanner'dagidek — [ScanMode]): [ScanMode.book] va
///   [ScanMode.text] ham avval kamerani ochadi, varaqlar esa o'z sahifasiga
///   boradi ([capturePath]: kitobda — bo'lish chizig'i, matnda — o'qilgan
///   matn); [ScanMode.idCard] va [ScanMode.idPhoto] — bosqichli sahifa darhol
///   ochiladi (kamera sahifaning o'zidan). Sahifalar `features/scanner/capture`
///   da (`ScanCaptureScreen`), yo'li — `app_router.dart` da.
abstract final class ScanLauncher {
  static bool _running = false;

  /// Bosqichli sahifa hozirgina ochildi (ikki marta bosish ikkita sahifa ochmasin).
  static DateTime? _pushedAt;

  /// Skaner hozir ochiqmi (testlar uchun).
  @visibleForTesting
  static bool get debugRunning => _running;

  /// Testlar uchun: "hozirgina ochildi" belgisi tozalanadi.
  @visibleForTesting
  static void debugReset() => _pushedAt = null;

  /// O'zimizning kamera (iPhone, hujjat va matn). 2026-11-25, egasi: "suratga olish qismini orqaga qaytar —
  /// 4 ta ramkali g'alati bo'lib qoldi" — o'chiq, avvalgi iPhone skaneri (VisionKit) ishlaydi; studiya o'zgarmagan.
  static bool useOwnCamera = false;

  /// Rejim sahifalari yo'li (`/scans` ostida — rol cheklovi "Skanerlarim"dagidek).
  static const capturePath = '/scans/capture';

  /// [mode] sahifasining manzili: `/scans/capture?mode=idCard&from=list`.
  static String captureLocation(ScanMode mode, {bool fromList = false}) =>
      Uri(path: capturePath, queryParameters: {'mode': mode.name, if (fromList) 'from': 'list'}).toString();

  /// Kitobda bitta skanga ko'pi bilan shuncha yoyilma (har biri ikki sahifa bo'ladi).
  static const maxSpreads = ScanLimits.maxPages ~/ 2;

  /// Skanerni ochadi. [mode] — skanerlash turi (standart — oddiy hujjat).
  /// [fromList] — "Skanerlarim"dan (saqlangach o'sha sahifaga qaytiladi,
  /// xabarda "Skanerlarim" havolasi bo'lmaydi).
  static Future<void> start(BuildContext context, {ScanMode mode = ScanMode.document, bool fromList = false}) async {
    if (_running || AppLockTrip.blocking) return;
    // iPhone: hujjat va matn — o'zimizning kamera (rasm olinishi bilan kesiladi va darhol studiyaga
    // o'tadi; VisionKit'ning oraliq "Saqlash" oynasi yo'q). Kitob va ID karta — bir necha suratli, VisionKit.
    final custom =
        mode == ScanMode.idPhoto ||
        (useOwnCamera &&
            (mode == ScanMode.document || mode == ScanMode.text) &&
            ProviderScope.containerOf(context, listen: false).read(docScannerProvider).galleryImport);
    if (custom) {
      final now = DateTime.now();
      final last = _pushedAt;
      if (last != null && now.difference(last) < const Duration(milliseconds: 700)) return;
      _pushedAt = now;
      unawaited(GoRouter.of(context).push(captureLocation(mode, fromList: fromList)));
      return;
    }
    // Tugma turgan vidjet skaner ochiq paytida yopilishi mumkin — konteyner va
    // router oldindan olinadi (`WidgetRef` yopilgan vidjetda ishlamaydi). Belgi
    // ulardan keyin qo'yiladi: bu yerdagi xato uni "band" holatda qoldirmasin.
    final container = ProviderScope.containerOf(context, listen: false);
    final router = GoRouter.of(context);
    final scanner = container.read(docScannerProvider);
    _running = true;
    final completer = Completer<DocScanPages?>();
    // Sahifa kutgan natija xatosi "ushlanmagan" deb chiqmasin (sahifa yopilgan bo'lsa ham).
    unawaited(completer.future.then((_) {}, onError: (_) {}));
    var opened = false;
    void open(int expected) {
      if (opened) return;
      opened = true;
      container.read(scanJobProvider.notifier).put(ScanJob(expected: expected, result: completer.future, mode: mode));
      // Kitob, ID karta va matn ham ko'rib chiqishda tayyorlanadi (ScanReviewController).
      final where = Routes.scanReviewFor(fromList: fromList);
      unawaited(router.push(where));
    }

    // Xato ko'rsatiladigan joy: tugma turgan sahifa, u yopilgan bo'lsa — ildiz navigator.
    BuildContext? surface() => context.mounted ? context : rootNavigatorKey.currentContext;
    try {
      AppLockTrip.expectReturn();
      final r = await scanner.scanPages(
        maxPages: switch (mode) {
          ScanMode.book => maxSpreads,
          // ID karta: old va orqa tomon.
          ScanMode.idCard => 2,
          _ => ScanLimits.maxPages,
        },
        quality: ScanLimits.quality,
        maxSide: ScanLimits.maxSide,
        onCaptured: (pages, _) => open(pages),
      );
      if (r != null) open(r.pages.length);
      completer.complete(r);
    } catch (error) {
      final e = error is DocScanException ? error : const DocScanException('scan');
      if (e.code == 'unavailable') container.invalidate(scannerAvailableProvider);
      if (opened) {
        // Sahifa ochiq: xatoni o'zi ko'rsatadi ("Qayta skanerlash" bilan).
        completer.completeError(e);
      } else {
        completer.complete(null);
        final ctx = surface();
        if (ctx != null && ctx.mounted) await showScanError(ctx, e);
      }
    } finally {
      _running = false;
    }
  }

  /// Skaner xatosini ko'rsatadi: kamera ruxsati — oyna ("Sozlamalarni ochish"),
  /// qolgani — qisqa xabar. `busy` — jim.
  static Future<void> showScanError(BuildContext context, DocScanException e) async {
    final l = AppLocalizations.of(context);
    if (e.code == 'camera_denied') {
      await showCameraSheet(context);
      return;
    }
    final text = scanErrorText(l, e);
    if (text == null || text.isEmpty) return;
    final messenger = ScaffoldMessenger.maybeOf(context) ?? rootMessengerKey.currentState;
    messenger
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  /// "Kameraga ruxsat berilmagan": tizim sozlamalarini ochadi (u yerdan qaytgach
  /// skanerni qayta bosish kifoya).
  static Future<void> showCameraSheet(BuildContext context) async {
    final l = AppLocalizations.of(context);
    final scanner = ProviderScope.containerOf(context, listen: false).read(docScannerProvider);
    await showActionSheet<void>(
      context,
      builder: (sheet) => ActionSheet(
        icon: AppIcons.duoLock,
        title: l.scannerCameraTitle,
        lead: l.scannerCameraLead,
        confirmLabel: l.scannerOpenSettings,
        onConfirm: () {
          Navigator.of(sheet).pop();
          AppLockTrip.expectReturn();
          unawaited(scanner.openSettings());
        },
        cancelLabel: l.commonBack,
        onCancel: () => Navigator.of(sheet).pop(),
      ),
    );
  }
}

/// Skaner xatosining matni: null — aytiladigan gap yo'q (`busy`).
String? scanErrorText(AppLocalizations l, DocScanException e) => switch (e.code) {
  'busy' => null,
  'camera_denied' => l.scannerCameraShort,
  'camera_restricted' => l.scannerCameraRestricted,
  'unavailable' => l.scannerUnavailable,
  'network' => l.scannerNetwork,
  'write' => l.scannerWriteFailed,
  'import' => l.scannerImportFailed,
  _ => l.scannerFailed,
};

/// Skan chegaralari (egasi, 2026-11-21): bitta hujjatga 30 sahifagacha, varaq
/// uzun tomoni ≤ 2500 px, JPEG sifati 0,8.
abstract final class ScanLimits {
  static const maxPages = 30;
  static const maxSide = 2500;
  static const quality = 0.8;
}
