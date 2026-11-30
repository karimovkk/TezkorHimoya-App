import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/doc_requests/doc_scanner.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/scanner/scan_job.dart';
import 'package:tezkor_himoya_app/core/scanner/scan_launcher.dart' show ScanLimits;
import 'package:tezkor_himoya_app/features/scanner/logic/scan_services.dart';

bool _picking = false;

/// "Skanerlarim" → "Galereyadan" (iPhone): suratlar tanlanadi, ko'rib chiqish
/// sahifasi darhol skelet bilan ochiladi, varaqlar (hujjat chetlari kesilgan)
/// keyin keladi. Tanlagich nusxalari varaq bo'lgach o'chiriladi. Ikki marta
/// bosish — e'tiborsiz.
Future<void> startGalleryScan(BuildContext context) async {
  if (_picking) return;
  _picking = true;
  final container = ProviderScope.containerOf(context, listen: false);
  final router = GoRouter.of(context);
  final gallery = container.read(scanGalleryProvider);
  final scanner = container.read(docScannerProvider);
  var paths = const <String>[];
  try {
    paths = await gallery.pick();
    if (paths.isEmpty) return;
    final completer = Completer<DocScanPages?>();
    unawaited(completer.future.then((_) {}, onError: (_) {}));
    container
        .read(scanJobProvider.notifier)
        .put(ScanJob(expected: math.min(paths.length, ScanLimits.maxPages), result: completer.future));
    unawaited(router.push(Routes.scanReviewFor(fromList: true)));
    try {
      completer.complete(
        await scanner.importImages(
          paths,
          maxPages: ScanLimits.maxPages,
          quality: ScanLimits.quality,
          maxSide: ScanLimits.maxSide,
        ),
      );
    } catch (e) {
      completer.completeError(e is DocScanException ? e : const DocScanException('import'));
    }
  } catch (_) {
    // Tanlagich ochilmadi — jim (keyingi bosishda yana).
  } finally {
    _picking = false;
    if (paths.isNotEmpty) unawaited(gallery.discard(paths));
  }
}
