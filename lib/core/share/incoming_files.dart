import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/json_read.dart';
import 'package:tezkor_himoya_app/core/router/navigator_keys.dart';
import 'package:tezkor_himoya_app/core/scanner/local_scans.dart';
import 'package:tezkor_himoya_app/core/scanner/scans_store.dart';
import 'package:tezkor_himoya_app/core/security/app_lock_trip.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/share/share_outbox.dart';
import 'package:tezkor_himoya_app/core/share/share_targets.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';

/// Boshqa ilovadan kelgan fayllar navbati (kanal `tezkor/incoming_files`: iOS — `IncomingFilesBridge`, Android —
/// `IncomingFilesPlugin`). Native tomon faylni ilova keshiga ko'chiradi va `incoming` signalini beradi; bu yerda
/// `take` bilan olinadi. Sovuq ishga tushishda ham yo'qolmaydi (ilova ochilganda bir marta o'qiladi).
final incomingFilesProvider = NotifierProvider<IncomingFiles, List<OutboxFile>>(IncomingFiles.new);

class IncomingFiles extends Notifier<List<OutboxFile>> {
  static const _channel = MethodChannel('tezkor/incoming_files');

  /// Testlarda o'chiq.
  static bool enabled = !Platform.environment.containsKey('FLUTTER_TEST');

  @override
  List<OutboxFile> build() {
    if (enabled) {
      _channel.setMethodCallHandler((call) async {
        if (call.method == 'incoming') await _take();
      });
      unawaited(_take());
    }
    return const [];
  }

  Future<void> _take() async {
    try {
      final raw = await _channel.invokeListMethod<Object?>('take') ?? const [];
      final files = [
        for (final r in raw)
          if (str(dict(r)['path']).isNotEmpty)
            OutboxFile(
              path: str(dict(r)['path']),
              name: str(dict(r)['name'], 'document'),
              size: intOf(dict(r)['size'], 0),
            ),
      ];
      if (files.isNotEmpty && ref.mounted) state = [...state, ...files];
    } on MissingPluginException {
      return;
    } on PlatformException {
      return;
    }
  }

  /// Ko'rsatish uchun oladi va bo'shatadi.
  List<OutboxFile> take() {
    final out = state;
    state = const [];
    return out;
  }
}

/// Kelgan fayl → "Qayerga saqlaymiz?" (Skanerlarimga — faqat PDF; Fayllarimga — advokat/yurist; chatga). Hisobga
/// kirilmagan yoki ilova qulfi turgan bo'lsa — kutadi (fayl navbatda qoladi). `MaterialApp.router(builder:)` ichida.
class IncomingFilesHost extends ConsumerStatefulWidget {
  const IncomingFilesHost({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<IncomingFilesHost> createState() => _IncomingFilesHostState();
}

class _IncomingFilesHostState extends ConsumerState<IncomingFilesHost> {
  bool _showing = false;
  Timer? _retry;

  @override
  void dispose() {
    _retry?.cancel();
    super.dispose();
  }

  void _maybeShow() {
    if (_showing || !mounted) return;
    if (ref.read(incomingFilesProvider).isEmpty) return;
    final session = ref.read(sessionProvider);
    final ctx = rootNavigatorKey.currentContext;
    if (!session.isSignedIn || AppLockTrip.blocking || ctx == null || !ctx.mounted) {
      // Kirish, qulf yoki navigator tayyor emas — biroz keyin yana.
      _retry?.cancel();
      _retry = Timer(const Duration(seconds: 2), _maybeShow);
      return;
    }
    unawaited(_show(ctx));
  }

  Future<void> _show(BuildContext ctx) async {
    _showing = true;
    try {
      final files = ref.read(incomingFilesProvider.notifier).take();
      if (files.isEmpty) return;
      final l = AppLocalizations.of(ctx);
      final pdfs = files.every((f) => f.isPdf);
      final choice = await showShareTargets(
        ctx,
        ref,
        files,
        title: l.shareIncomingTitle,
        onScans: pdfs ? () => _toScans(ctx, files) : null,
      );
      if (choice == null) {
        // Yopildi — vaqtinchalik nusxalar tashlanadi.
        ref.read(shareOutboxProvider.notifier)
          ..put(files)
          ..clear();
      }
    } finally {
      _showing = false;
      if (mounted && ref.read(incomingFilesProvider).isNotEmpty) _maybeShow();
    }
  }

  /// PDF'lar "Skanerlarim"ga (faqat shu telefonda).
  Future<void> _toScans(BuildContext ctx, List<OutboxFile> files) async {
    final l = AppLocalizations.of(ctx);
    final userId = ref.read(sessionProvider).user?.id ?? '';
    if (userId.isEmpty) return;
    final store = ref.read(scansStoreProvider);
    var ok = 0;
    for (final f in files) {
      try {
        final src = File(f.path);
        final bytes = await src.readAsBytes();
        final name = f.name.toLowerCase().endsWith('.pdf') ? f.name.substring(0, f.name.length - 4) : f.name;
        await store.create(
          userId,
          name: name,
          pages: _pagesOf(bytes),
          writePdf: (path) async {
            await File(path).writeAsBytes(bytes, flush: true);
            return bytes.length;
          },
        );
        ok++;
        unawaited(src.delete().then((_) {}, onError: (Object _) {}));
      } catch (_) {}
    }
    ref.invalidate(localScansProvider);
    if (ctx.mounted) showSnack(ctx, ok > 0 ? l.scannerSaved : l.scannerSaveFailed);
  }

  /// PDF varaqlari soni (taxminiy: `/Type /Page` belgilari; topilmasa — 1).
  static int _pagesOf(Uint8List bytes) {
    final text = String.fromCharCodes(bytes);
    final n = RegExp(r'/Type\s*/Page(?![s\w])').allMatches(text).length;
    return n > 0 ? n : 1;
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(incomingFilesProvider, (_, next) {
      if (next.isNotEmpty) WidgetsBinding.instance.addPostFrameCallback((_) => _maybeShow());
    });
    ref.listen(sessionProvider.select((s) => s.isSignedIn), (_, signed) {
      if (signed) _maybeShow();
    });
    return widget.child;
  }
}
