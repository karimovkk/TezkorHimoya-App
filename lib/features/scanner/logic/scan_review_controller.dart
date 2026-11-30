import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/core/doc_requests/doc_scanner.dart';
import 'package:tezkor_himoya_app/core/scanner/saved_scan.dart';
import 'package:tezkor_himoya_app/core/scanner/scan_job.dart';
import 'package:tezkor_himoya_app/core/scanner/scan_launcher.dart' show ScanLimits;
import 'package:tezkor_himoya_app/core/scanner/scans_store.dart';
import 'package:tezkor_himoya_app/core/security/app_lock_trip.dart';
import 'package:tezkor_himoya_app/features/scanner/capture/data/book_split.dart';
import 'package:tezkor_himoya_app/features/scanner/capture/data/id_card_sheet.dart';
import 'package:tezkor_himoya_app/features/scanner/data/edit/scan_mark_burner.dart';
import 'package:tezkor_himoya_app/features/scanner/data/edit/scan_mark_text.dart';
import 'package:tezkor_himoya_app/features/scanner/data/edit/scan_marks.dart';
import 'package:tezkor_himoya_app/features/scanner/data/edit/scan_overlay.dart';
import 'package:tezkor_himoya_app/features/scanner/data/scan_filter.dart';
import 'package:tezkor_himoya_app/features/scanner/data/scan_quad.dart';
import 'package:tezkor_himoya_app/features/scanner/data/scan_renderer.dart';
import 'package:tezkor_himoya_app/features/scanner/logic/scan_files.dart';
import 'package:tezkor_himoya_app/features/scanner/logic/scan_names.dart';
import 'package:tezkor_himoya_app/features/scanner/logic/scan_review_state.dart';
import 'package:tezkor_himoya_app/features/scanner/logic/scan_services.dart';
import 'package:tezkor_himoya_app/features/scanner/logic/scans_revision.dart';
import 'package:tezkor_himoya_app/features/scanner/data/scan_pdf_options.dart';

/// Rasm sifatida ulashishga tayyor fayllar va ularning papkasi.
class ScanImagesExport {
  const ScanImagesExport(this.paths, this.dir);

  final List<String> paths;
  final Directory dir;
}

/// Skanerdan keyingi ko'rib chiqish (2026-11-21; CamScanner'dagidek tahrir —
/// 2026-11-24): sahifalar tartibi, kesish (perspektiva bilan), filtrlar,
/// burish, o'chirish ("Qaytarish" bilan), qo'shish (kamera yoki — iPhone'da —
/// galereya), nom, ko'rish/ulashish (PDF yoki JPG) va "PDF saqlash".
///
/// - Sahifalar — skanerning vaqtinchalik JPEG'lari; ular o'zgarmaydi. Kesish
///   va filtr natijasi fonda, bittadan tayyorlanadi ([ScanRenderer], fon
///   isolate) — ko'rib turilgan yoki hozirgina o'zgartirilgan sahifa birinchi.
///   Yangi skan sahifalariga «Avto» filtr ([ScanFilter.standard]).
/// - Saqlash, ko'rish va ulashish hamma sahifa tayyor bo'lishini kutadi.
/// - Sahifa yopilganda (saqlangan yoki yo'q) hamma vaqtinchalik fayllar
///   o'chiriladi (o'chirilib "Qaytarish" kutayotganlari, tahrir natijalari,
///   ko'rish uchun yig'ilgan PDF ham); yopilgandan keyin kelgan varaqlar ham.
/// - Bitta hujjatga [ScanLimits.maxPages] tagacha: ortig'i olinmaydi va bir
///   marta aytiladi.
final scanReviewProvider = NotifierProvider.autoDispose<ScanReviewController, ScanReviewState>(
  ScanReviewController.new,
);

class ScanReviewController extends Notifier<ScanReviewState> {
  late ScanFiles _files;
  late ScanRenderer _renderer;
  late ScanTextRasterizer _rasterizer;
  int _seq = 0;
  int _noticeSeq = 0;
  bool _disposed = false;
  bool _attached = false;

  /// Shu sahifaning hamma vaqtinchalik varaqlari (o'chirilganlar, asl nusxalar va tahrir natijalari ham).
  final _owned = <String>{};

  Directory? _previewDir;
  String? _previewPath;
  int _previewRevision = -1;
  String _previewTitle = '';

  // Tahrir navbati.
  bool _draining = false;
  int? _priority;
  Directory? _workDir;
  int _renderSeq = 0;
  Completer<void>? _idle;

  /// Eski skaner papkalari ilova ishga tushgach bir marta tozalanadi.
  static bool _swept = false;

  @override
  ScanReviewState build() {
    // `onDispose` ichida va yopilgandan keyin `ref` ishlatilmaydi — oldindan olinadi.
    _files = ref.read(scanFilesProvider);
    _renderer = ref.read(scanRendererProvider);
    _rasterizer = ref.read(scanTextRasterizerProvider);
    ref.onDispose(_dispose);
    return const ScanReviewState();
  }

  void _dispose() {
    _disposed = true;
    final owned = _owned.toList();
    _owned.clear();
    unawaited(_files.discardPages(owned));
    final dir = _previewDir;
    if (dir != null) unawaited(_files.dropPreviewDir(dir));
    final idle = _idle;
    _idle = null;
    idle?.complete();
  }

  bool get _alive => !_disposed && ref.mounted;

  ReviewNotice _notice(ReviewNoticeKind kind, {DocScanException? error}) =>
      ReviewNotice(kind, ++_noticeSeq, error: error);

  /// Skanerdan kelgan ish (bir marta; ikkinchisi e'tiborsiz).
  void attach(ScanJob job) {
    if (_attached) return;
    _attached = true;
    _mode = job.mode;
    state = state.copyWith(pending: job.expected.clamp(0, ScanLimits.maxPages));
    unawaited(_receive(_shaped(job.result, job.mode)));
    if (!_swept) {
      _swept = true;
      unawaited(_files.sweepStale(keep: _owned));
    }
  }

  /// Skanerlash turi (birinchi ish). [ScanMode.text] — sahifa kelgach matn darhol ochiladi.
  ScanMode _mode = ScanMode.document;

  /// Matn rejimi: ko'rib chiqish ekrani birinchi sahifa matnini bir marta ochadi.
  bool takeTextFirst() {
    if (_mode != ScanMode.text || state.pages.isEmpty) return false;
    _mode = ScanMode.document;
    return true;
  }

  /// Rejimga qarab sahifalar tayyorlanadi (fon isolate'da): kitob — har yoyilma
  /// o'rtasidan ikki sahifaga; ID karta — old va orqa tomon bitta A4 varaqda,
  /// haqiqiy karta o'lchamida. Asl fayllar o'chiriladi.
  static Future<DocScanPages?> _shaped(Future<DocScanPages?> result, ScanMode mode) async {
    final r = await result;
    if (r == null || r.pages.isEmpty) return r;
    switch (mode) {
      case ScanMode.book:
        final out = <DocScanPage>[];
        for (final (i, p) in r.pages.indexed) {
          final (left, right) = await BookSplit.splitInBackground(
            p.path,
            outDir: File(p.path).parent.path,
            stem: 'book_${DateTime.now().microsecondsSinceEpoch}_$i',
          );
          out.addAll([left, right]);
          _deleteQuietly(p);
        }
        return DocScanPages(pages: out, total: r.total * 2);
      case ScanMode.idCard:
        final sides = r.pages.take(2).toList();
        final page = await IdCardSheet.composeInBackground([
          for (final p in sides) IdCardSide(p.path),
        ], outPath: '${File(sides.first.path).parent.path}/idcard_${DateTime.now().microsecondsSinceEpoch}.jpg');
        for (final p in r.pages) {
          _deleteQuietly(p);
        }
        return DocScanPages(pages: [page], total: 1);
      case ScanMode.document || ScanMode.text || ScanMode.idPhoto:
        return r;
    }
  }

  static void _deleteQuietly(DocScanPage p) {
    for (final path in [p.path, ?p.original?.path]) {
      try {
        File(path).deleteSync();
      } catch (_) {}
    }
  }

  Future<void> _receive(Future<DocScanPages?> result) async {
    try {
      final r = await result;
      if (!_alive) {
        if (r != null) unawaited(_files.discardPages(_pathsOf(r.pages)));
        return;
      }
      if (r == null) {
        state = state.copyWith(pending: 0);
      } else {
        _append(r);
      }
    } on DocScanException catch (e) {
      if (!_alive) return;
      state = state.copyWith(
        pending: 0,
        failure: state.pages.isEmpty ? e : null,
        notice: state.pages.isEmpty ? null : _notice(ReviewNoticeKind.scanError, error: e),
      );
    } catch (_) {
      if (!_alive) return;
      const e = DocScanException('write');
      state = state.copyWith(
        pending: 0,
        failure: state.pages.isEmpty ? e : null,
        notice: state.pages.isEmpty ? null : _notice(ReviewNoticeKind.scanError, error: e),
      );
    }
  }

  static List<String> _pathsOf(Iterable<DocScanPage> pages) => [
    for (final p in pages) ...[p.path, ?p.original?.path],
  ];

  void _append(DocScanPages r) {
    final room = ScanLimits.maxPages - state.pages.length;
    final take = r.pages.take(room < 0 ? 0 : room).toList();
    final extra = r.pages.skip(take.length).toList();
    _owned.addAll(_pathsOf(take));
    if (extra.isNotEmpty) unawaited(_files.discardPages(_pathsOf(extra)));
    final dropped = r.dropped > 0 || extra.isNotEmpty;
    state = state.copyWith(
      pages: [
        ...state.pages,
        for (final p in take)
          ReviewPage(
            key: ++_seq,
            scan: p,
            // Avto filtr va tiniqlik (matn chetlari keskin) — yangi skan darhol tiniq.
            edit: const ScanEdit(
              filter: ScanFilter.standard,
              overlay: ScanOverlay(adjust: ScanAdjust(detail: ScanAdjust.autoDetail)),
            ),
          ),
      ],
      pending: 0,
      clearFailure: true,
      revision: state.revision + 1,
      notice: dropped ? _notice(ReviewNoticeKind.dropped) : null,
    );
    _kick();
  }

  /// Kamera bilan yana sahifalar (skaner qolgan joy bilan ochiladi).
  Future<void> addFromCamera() async {
    if (!state.canAdd || AppLockTrip.blocking) return;
    final scanner = ref.read(docScannerProvider);
    state = state.copyWith(task: ReviewTask.adding);
    try {
      AppLockTrip.expectReturn();
      final r = await scanner.scanPages(
        maxPages: state.room,
        quality: ScanLimits.quality,
        maxSide: ScanLimits.maxSide,
        onCaptured: (pages, _) {
          if (_alive) state = state.copyWith(pending: pages.clamp(0, state.room));
        },
      );
      if (!_alive) {
        if (r != null) unawaited(_files.discardPages(_pathsOf(r.pages)));
        return;
      }
      state = state.copyWith(task: ReviewTask.none, pending: 0);
      if (r != null) _append(r);
    } on DocScanException catch (e) {
      if (!_alive) return;
      if (e.code == 'unavailable') ref.invalidate(scannerAvailableProvider);
      state = state.copyWith(
        task: ReviewTask.none,
        pending: 0,
        notice: _notice(ReviewNoticeKind.scanError, error: e),
      );
    }
  }

  /// Galereyadan (iPhone): tanlangan suratlar — hujjat chetlari kesilgan varaqlar.
  Future<void> addFromGallery() async {
    if (!state.canAdd || AppLockTrip.blocking) return;
    final gallery = ref.read(scanGalleryProvider);
    final scanner = ref.read(docScannerProvider);
    state = state.copyWith(task: ReviewTask.adding);
    var picked = const <String>[];
    try {
      picked = await gallery.pick();
      if (!_alive) return;
      if (picked.isEmpty) {
        state = state.copyWith(task: ReviewTask.none);
        return;
      }
      final room = state.room;
      state = state.copyWith(pending: picked.length.clamp(0, room));
      final r = await scanner.importImages(
        picked,
        maxPages: room,
        quality: ScanLimits.quality,
        maxSide: ScanLimits.maxSide,
      );
      if (!_alive) {
        unawaited(_files.discardPages(_pathsOf(r.pages)));
        return;
      }
      state = state.copyWith(task: ReviewTask.none, pending: 0);
      _append(r);
    } catch (e) {
      if (!_alive) return;
      final error = e is DocScanException ? e : const DocScanException('import');
      state = state.copyWith(
        task: ReviewTask.none,
        pending: 0,
        notice: _notice(ReviewNoticeKind.scanError, error: error),
      );
    } finally {
      if (picked.isNotEmpty) unawaited(gallery.discard(picked));
    }
  }

  /// Sahifani [from] joyidan [to] joyiga ko'chiradi.
  void move(int from, int to) {
    if (!_alive) return;
    final pages = [...state.pages];
    if (from < 0 || from >= pages.length || from == to) return;
    final p = pages.removeAt(from);
    pages.insert(to.clamp(0, pages.length), p);
    state = state.copyWith(pages: pages, revision: state.revision + 1);
  }

  /// 90° soat yo'nalishida.
  void rotate(int key) => _update(key, (p) => p.copyWith(turns: (p.turns + 1) % 4));

  /// Sahifa filtri (tahrir navbatida shu sahifa birinchi; "Ortga" bilan qaytadi).
  void setFilter(int key, ScanFilter filter) => _update(key, (p) => p.recorded(_filtered(p.edit, filter)));

  /// Filtr bilan tiniqlik: «Asl» — haqiqatan asl (tiniqliksiz), boshqasiga qaytilganda avtomatik tiniqlik qaytadi.
  static ScanEdit _filtered(ScanEdit e, ScanFilter f) {
    final a = e.adjust;
    final detail = f == ScanFilter.original
        ? 0.0
        : (e.filter == ScanFilter.original && a.detail == 0 ? ScanAdjust.autoDetail : a.detail);
    final next = e.withFilter(f);
    return detail == a.detail ? next : next.withOverlay(next.overlay.withAdjust(a.copyWith(detail: detail)));
  }

  /// Sahifa qatlami ([ScanOverlay]: sozlash, imzo, belgilar, o'chirg'ich, suv
  /// belgisi) — bitta qadam bo'lib tarixga yoziladi.
  void setOverlay(int key, ScanOverlay overlay) => _update(key, (p) => p.recorded(p.edit.withOverlay(overlay)));

  /// "Ortga": sahifaning oldingi tahriri.
  void undoEdit(int key) => _update(key, (p) {
    if (!p.canUndo) return p;
    final past = [...p.undo];
    final prev = past.removeLast();
    return p.copyWith(edit: prev, undo: List.unmodifiable(past), redo: List.unmodifiable([...p.redo, p.edit]));
  });

  /// "Qaytarish": "Ortga" qilingan tahrir.
  void redoEdit(int key) => _update(key, (p) {
    if (!p.canRedo) return p;
    final next = [...p.redo];
    final edit = next.removeLast();
    return p.copyWith(edit: edit, redo: List.unmodifiable(next), undo: List.unmodifiable([...p.undo, p.edit]));
  });

  /// Imzo yoki boshqa belgilarni ([marks], [from] sahifasidagi joyida) qolgan
  /// hamma sahifaga ham qo'yadi (har biriga — o'z id'si bilan, tarixga
  /// yoziladi). O'zgargan sahifalar soni qaytadi.
  int copyMarksToAll(int from, List<ScanMark> marks) {
    if (!_alive || marks.isEmpty) return 0;
    final pages = [
      for (final p in state.pages) p.key == from ? p : p.recorded(p.edit.withOverlay(p.edit.overlay.appended(marks))),
    ];
    final changed = pages.length - 1;
    if (changed <= 0) return 0;
    _priority = from;
    state = state.copyWith(pages: pages, revision: state.revision + 1);
    _kick();
    return changed;
  }

  /// Suv belgisi hamma sahifaga ([watermark] = null — hammasidan olib
  /// tashlanadi). O'zgargan sahifalar soni qaytadi.
  int setWatermarkAll(ScanWatermark? watermark, {int? first}) {
    if (!_alive) return 0;
    var changed = 0;
    final pages = <ReviewPage>[];
    for (final p in state.pages) {
      final next = p.edit.withOverlay(p.edit.overlay.withWatermark(watermark));
      if (next == p.edit) {
        pages.add(p);
      } else {
        changed++;
        pages.add(p.recorded(next));
      }
    }
    if (changed == 0) return 0;
    _priority = first;
    state = state.copyWith(pages: pages, revision: state.revision + 1);
    _kick();
    return changed;
  }

  /// Imzo rasmini ([path] — saqlangan imzo yoki yangi chizilgani) shu ko'rib
  /// chiqishning vaqtinchalik papkasiga ko'chiradi: saqlangan imzo keyin
  /// o'chirilsa ham sahifadagisi qoladi; ko'rib chiqish yopilganda o'chiriladi.
  /// Bo'lmasa — null.
  Future<String?> adoptSignature(String path) async {
    if (!_alive) return null;
    try {
      final dir = _workDir ??= await _files.newWorkDir();
      if (!_alive) return null;
      final out = '${dir.path}/sign_${++_renderSeq}.png';
      if (!await _files.copy(path, out)) return null;
      _owned.add(out);
      return _alive ? out : null;
    } catch (_) {
      return null;
    }
  }

  /// Hamma sahifaga bitta filtr; [first] — birinchi tayyorlanadigan sahifa
  /// (ko'rib turilgani). O'zgargan sahifalar soni qaytadi.
  int setFilterAll(ScanFilter filter, {int? first}) {
    if (!_alive) return 0;
    var changed = 0;
    final pages = <ReviewPage>[];
    for (final p in state.pages) {
      if (p.edit.filter == filter) {
        pages.add(p);
      } else {
        changed++;
        pages.add(p.recorded(_filtered(p.edit, filter)));
      }
    }
    if (changed == 0) return 0;
    _priority = first;
    state = state.copyWith(pages: pages, revision: state.revision + 1);
    _kick();
    return changed;
  }

  /// Kesish ([quad] — [ReviewPage.base] da; null — skaner kesgani) va burilish.
  void setCrop(int key, ScanQuad? quad, {int? turns}) =>
      _update(key, (p) => p.recorded(p.edit.withCrop(quad)).copyWith(turns: turns == null ? null : turns % 4));

  /// Shu sahifa ko'rib turilibdi — tahriri birinchi tayyorlanadi.
  void focus(int key) {
    if (_priority == key) return;
    _priority = key;
  }

  void _update(int key, ReviewPage Function(ReviewPage) change) {
    if (!_alive) return;
    final i = state.indexOf(key);
    if (i < 0) return;
    final pages = [...state.pages];
    final before = pages[i];
    final after = change(before);
    if (identical(after, before)) return;
    pages[i] = after;
    state = state.copyWith(pages: pages, revision: state.revision + 1);
    if (after.edit != before.edit) {
      _priority = key;
      _kick();
    }
  }

  /// O'chiradi; "Qaytarish" uchun ma'lumot qaytaradi (fayli sahifa yopilguncha turadi).
  RemovedPage? remove(int key) {
    if (!_alive) return null;
    final i = state.indexOf(key);
    if (i < 0) return null;
    final pages = [...state.pages];
    final p = pages.removeAt(i);
    state = state.copyWith(pages: pages, revision: state.revision + 1);
    return RemovedPage(p, i, i + 1);
  }

  /// O'chirilgan sahifani joyiga qaytaradi (chegara to'lmagan bo'lsa).
  void undo(RemovedPage removed) {
    if (!_alive) return;
    if (state.indexOf(removed.page.key) >= 0 || state.full) return;
    final pages = [...state.pages];
    pages.insert(removed.index.clamp(0, pages.length), removed.page);
    state = state.copyWith(pages: pages, revision: state.revision + 1);
    _kick();
  }

  // ── Tahrir navbati ──

  void _kick() {
    if (!_draining && state.pages.any((p) => p.pending)) unawaited(_drain());
  }

  ReviewPage? _next() {
    final first = _priority;
    if (first != null) {
      final p = state.pageOf(first);
      if (p != null && p.pending) return p;
    }
    for (final p in state.pages) {
      if (p.pending) return p;
    }
    return null;
  }

  Future<void> _drain() async {
    _draining = true;
    try {
      while (_alive) {
        final page = _next();
        if (page == null) break;
        final edit = page.edit;
        DocScanPage? out;
        String? basePath;
        try {
          final dir = _workDir ??= await _files.newWorkDir();
          if (!_alive) return;
          final seq = ++_renderSeq;
          final path = '${dir.path}/edit_${page.key}_$seq.jpg';
          _owned.add(path);
          if (edit.hasMarks) {
            basePath = '${dir.path}/base_${page.key}_$seq.jpg';
            _owned.add(basePath);
          }
          final rasters = await _rasters(edit.overlay);
          if (!_alive) return;
          out = await _renderer.render(
            ScanRenderSpec(
              source: page.renderSource.path,
              outPath: path,
              quad: edit.warps ? edit.crop!.toList() : null,
              filter: edit.filter,
              maxSide: ScanLimits.maxSide,
              quality: (ScanLimits.quality * 100).round(),
              overlay: edit.overlay,
              texts: rasters.texts,
              watermarkText: rasters.watermark,
              baseOutPath: basePath,
            ),
          );
        } catch (_) {
          out = null;
        }
        if (!_alive) return;
        final i = state.indexOf(page.key);
        final current = i < 0 ? null : state.pages[i];
        if (current == null || current.edit != edit) {
          // Tahrir o'zgardi yoki sahifa o'chirildi — natija eskirdi.
          if (out != null) unawaited(_files.discardPages([out.path, ?basePath]));
          continue;
        }
        final pages = [...state.pages];
        if (out == null) {
          pages[i] = current.copyWith(failed: edit);
          state = state.copyWith(
            pages: pages,
            revision: state.revision + 1,
            notice: _notice(ReviewNoticeKind.renderFailed),
          );
          continue;
        }
        final oldRender = current.render;
        final base = basePath == null
            ? null
            : DocScanPage(path: basePath, width: out.width, height: out.height, bytes: out.bytes);
        pages[i] = current.copyWith(render: ScanRender(edit, out, base: base), clearFailed: true);
        state = state.copyWith(pages: pages, revision: state.revision + 1);
        if (oldRender != null) {
          final stale = [oldRender.page.path, ?oldRender.base?.path]
            ..removeWhere((p) => p == out!.path || p == basePath);
          if (stale.isNotEmpty) unawaited(_files.discardPages(stale));
        }
      }
    } finally {
      _draining = false;
      final idle = _idle;
      _idle = null;
      idle?.complete();
    }
  }

  /// Matn belgilari va suv belgisi rasmlari (asosiy isolate'da — shrift
  /// dvigateli shu yerda). Shrift o'lchami natija eniga yaqin: kesilgan varaq
  /// eni noma'lum, shuning uchun uzun tomon ([ScanLimits.maxSide]) bo'yicha.
  Future<({Map<int, ScanRaster> texts, ScanRaster? watermark})> _rasters(ScanOverlay o) async {
    final texts = <int, ScanRaster>{};
    ScanRaster? wm;
    if (!o.hasMarks) return (texts: texts, watermark: wm);
    final rasterizer = _rasterizer;
    const side = ScanLimits.maxSide * 0.75;
    for (final m in o.marks) {
      if (m is! ScanTextMark || m.text.trim().isEmpty) continue;
      texts[m.id] = await rasterizer.text(m.text, argb: m.argb, fontPx: (m.size * side).clamp(8.0, 480.0));
    }
    final w = o.watermark;
    if (w != null && !w.isEmpty) {
      wm = await rasterizer.watermark(w.text, argb: w.argb, fontPx: (w.size * side).clamp(8.0, 480.0));
    }
    return (texts: texts, watermark: wm);
  }

  /// Hamma sahifa tahriri tayyor bo'lguncha kutadi.
  Future<void> _rendered() async {
    while (_alive && state.pages.any((p) => p.pending)) {
      final idle = _idle ??= Completer<void>();
      _kick();
      await idle.future;
    }
  }

  // ── Eksport ──

  /// Ko'rish va ulashish uchun vaqtinchalik PDF (sahifalar o'zgarmagan bo'lsa —
  /// avvalgisi). Yig'ib bo'lmasa — null (xabar beriladi).
  Future<String?> preparePdf({required String title}) async {
    if (!state.canExport) return null;
    final name = ScanNames.fileName(title);
    final builder = ref.read(scanPdfBuilderProvider);
    state = state.copyWith(task: ReviewTask.building);
    try {
      await _rendered();
      if (!_alive) return null;
      final current = _previewPath;
      // Kichik sinxron tekshiruv (stat) — kutish shart emas.
      if (current != null &&
          _previewRevision == state.revision &&
          _previewTitle == title &&
          File(current).existsSync()) {
        state = state.copyWith(task: ReviewTask.none);
        return current;
      }
      final revision = state.revision;
      final pages = [for (final p in state.pages) p.pdf];
      final dir = _previewDir ??= await _files.newPreviewDir();
      if (!_alive) {
        unawaited(_files.dropPreviewDir(dir));
        return null;
      }
      if (current != null) {
        try {
          File(current).deleteSync();
        } catch (_) {}
      }
      final path = '${dir.path}/$name';
      await builder.build(pages: pages, outPath: path, title: title);
      if (!_alive) {
        unawaited(_files.dropPreviewDir(dir));
        return null;
      }
      _previewPath = path;
      _previewRevision = revision;
      _previewTitle = title;
      state = state.copyWith(task: ReviewTask.none);
      return path;
    } catch (_) {
      if (!_alive) return null;
      _previewPath = null;
      state = state.copyWith(task: ReviewTask.none, notice: _notice(ReviewNoticeKind.buildFailed));
      return null;
    }
  }

  /// Rasmlar (JPG) sifatida ulashish uchun: har sahifa — tayyor natija,
  /// burilgani piksellariga "pishirilib". Nomlar: `<nom> 1.jpg`, `<nom> 2.jpg` …
  /// Tayyorlab bo'lmasa — null (xabar beriladi).
  Future<ScanImagesExport?> prepareImages({required String title}) async {
    if (!state.canExport) return null;
    state = state.copyWith(task: ReviewTask.exporting);
    Directory? dir;
    try {
      await _rendered();
      if (!_alive) return null;
      final pages = state.pages;
      dir = await _files.newShareDir();
      final paths = <String>[];
      for (var i = 0; i < pages.length; i++) {
        final p = pages[i];
        final out = '${dir.path}/${ScanNames.imageName(title, i + 1, pages.length)}';
        if (p.turns % 4 == 0) {
          if (!await _files.copy(p.image.path, out)) throw const ScanRenderException('write');
        } else {
          await _renderer.render(
            ScanRenderSpec(
              source: p.image.path,
              outPath: out,
              turns: p.turns,
              maxSide: ScanLimits.maxSide,
              quality: (ScanLimits.quality * 100).round(),
            ),
          );
        }
        if (!_alive) return null;
        paths.add(out);
      }
      state = state.copyWith(task: ReviewTask.none);
      return ScanImagesExport(paths, dir);
    } catch (_) {
      if (!_alive) return null;
      state = state.copyWith(task: ReviewTask.none, notice: _notice(ReviewNoticeKind.exportFailed));
      return null;
    }
  }

  /// "PDF saqlash": PDF (fon isolate'da), eskiz va yon fayl — shu hisobning
  /// papkasiga. Saqlanmasa — null (xabar beriladi).
  Future<SavedScan?> save({
    required String userId,
    required String title,
    ScanPdfOptions options = const ScanPdfOptions(),
  }) async {
    if (!state.canExport || userId.isEmpty) return null;
    final store = ref.read(scansStoreProvider);
    final builder = ref.read(scanPdfBuilderProvider);
    final thumbnailer = ref.read(scanThumbnailerProvider);
    state = state.copyWith(task: ReviewTask.saving);
    try {
      await _rendered();
      if (!_alive) return null;
      final pages = [for (final p in state.pages) p.pdf];
      final thumb = await thumbnailer.render(pages.first);
      final saved = await store.create(
        userId,
        name: title,
        pages: pages.length,
        writePdf: (path) => builder.build(pages: pages, outPath: path, title: title, options: options),
        thumbnail: thumb,
      );
      if (!_alive) return saved;
      ref.read(scansRevisionProvider.notifier).bump();
      state = state.copyWith(task: ReviewTask.none);
      return saved;
    } catch (_) {
      if (!_alive) return null;
      state = state.copyWith(task: ReviewTask.none, notice: _notice(ReviewNoticeKind.saveFailed));
      return null;
    }
  }
}
