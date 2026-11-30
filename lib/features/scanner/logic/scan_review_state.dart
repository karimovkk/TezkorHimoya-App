import 'package:flutter/foundation.dart';

import 'package:tezkor_himoya_app/core/doc_requests/doc_scanner.dart';
import 'package:tezkor_himoya_app/core/scanner/scan_launcher.dart' show ScanLimits;
import 'package:tezkor_himoya_app/features/scanner/data/edit/scan_marks.dart';
import 'package:tezkor_himoya_app/features/scanner/data/edit/scan_overlay.dart';
import 'package:tezkor_himoya_app/features/scanner/data/scan_filter.dart';
import 'package:tezkor_himoya_app/features/scanner/data/scan_pdf_writer.dart';
import 'package:tezkor_himoya_app/features/scanner/data/scan_quad.dart';

/// Sahifa tahriri (CamScanner'dagidek, 2026-11-24): kesish, filtr va qatlam
/// ([ScanOverlay]: «Sozlash», imzo, belgilar, o'chirg'ich, suv belgisi). Asl
/// skan fayli o'zgarmaydi — natija har safar undan qayta tayyorlanadi.
@immutable
class ScanEdit {
  const ScanEdit({this.crop, this.filter = ScanFilter.original, this.overlay = ScanOverlay.empty});

  /// Kesish to'rtburchagi [ReviewPage.base] da; null — skaner kesgani o'zi.
  final ScanQuad? crop;
  final ScanFilter filter;
  final ScanOverlay overlay;

  ScanAdjust get adjust => overlay.adjust;
  List<ScanMark> get marks => overlay.marks;
  ScanWatermark? get watermark => overlay.watermark;

  /// Kesish kerak (butun rasm emas).
  bool get warps => crop != null && !crop!.isFull;

  /// Belgilar yoki suv belgisi bor.
  bool get hasMarks => overlay.hasMarks;

  /// Belgilarsiz qism (kesish, filtr, sozlash) — tahrir paneli ostidagi rasm.
  ScanEdit get base => hasMarks
      ? ScanEdit(
          crop: crop,
          filter: filter,
          overlay: ScanOverlay(adjust: adjust),
        )
      : this;

  ScanEdit withFilter(ScanFilter f) => ScanEdit(crop: crop, filter: f, overlay: overlay);

  ScanEdit withCrop(ScanQuad? q) => ScanEdit(crop: q, filter: filter, overlay: overlay);

  ScanEdit withOverlay(ScanOverlay o) => ScanEdit(crop: crop, filter: filter, overlay: o);

  @override
  bool operator ==(Object other) =>
      other is ScanEdit && other.crop == crop && other.filter == filter && other.overlay == overlay;

  @override
  int get hashCode => Object.hash(crop, filter, overlay);
}

/// Tahrir natijasi: shu tahrir ([edit]) uchun tayyorlangan JPEG.
@immutable
class ScanRender {
  const ScanRender(this.edit, this.page, {this.base});

  final ScanEdit edit;
  final DocScanPage page;

  /// Belgilarsiz natija (kesish, filtr, sozlash) — tahrirda belgilar ostida
  /// chiziladi; belgi yo'q bo'lsa — null ([page] ning o'zi).
  final DocScanPage? base;

  /// [ScanEdit.base] uchun tayyor rasm.
  DocScanPage get basePage => base ?? page;
}

/// Ko'rib chiqishdagi bitta sahifa.
@immutable
class ReviewPage {
  const ReviewPage({
    required this.key,
    required this.scan,
    this.turns = 0,
    this.edit = const ScanEdit(),
    this.render,
    this.failed,
    this.undo = const [],
    this.redo = const [],
  });

  /// Tarix chuqurligi (har sahifada).
  static const historyDepth = 30;

  /// Sessiya ichida yagona (tartib o'zgarsa ham).
  final int key;

  /// Skaner bergan varaq (galereya suratida — kesilmagan asli va chetlari bilan).
  final DocScanPage scan;

  /// Soat yo'nalishidagi chorak burilishlar (0…3).
  final int turns;
  final ScanEdit edit;

  /// Oxirgi tayyorlangan natija (eskirgan bo'lishi mumkin — [ready]).
  final ScanRender? render;

  /// Shu tahrirni tayyorlab bo'lmadi (qayta urinilmaydi, asl rasm ishlatiladi).
  final ScanEdit? failed;

  /// Sahifa tahrirlari tarixi ("Ortga" / "Qaytarish"): oldingi va qaytariladigan tahrirlar.
  final List<ScanEdit> undo;
  final List<ScanEdit> redo;

  bool get canUndo => undo.isNotEmpty;
  bool get canRedo => redo.isNotEmpty;

  /// Kesish asosi: galereya suratining asli, bo'lmasa skan o'zi.
  DocScanPage get base => scan.original ?? scan;

  /// Galereya suratida topilgan hujjat chetlari ([base] da).
  ScanQuad? get detected => scan.original == null ? null : ScanQuad.fromList(scan.corners);

  /// Kesish ekranidagi boshlang'ich to'rtburchak.
  ScanQuad get cropQuad => edit.crop ?? detected ?? ScanQuad.full;

  /// Kesish va filtrsiz manba: skaner kesgani yoki (to'liq tanlangan) asl surat.
  DocScanPage get source => edit.crop != null && edit.crop!.isFull ? base : scan;

  /// Tayyorlash manbasi: o'z kesishi bo'lsa — asl surat, bo'lmasa skaner kesgani.
  DocScanPage get renderSource => edit.crop != null ? base : scan;

  /// Tahrir piksellarni o'zgartiradimi (kesish, filtr, sozlash yoki belgilar).
  bool get processed => edit.warps || edit.filter != ScanFilter.original || !edit.overlay.isEmpty;

  /// Belgilarsiz qismi uchun tayyor rasm (tahrir paneli ostida): tayyorlangan
  /// natijaning belgisiz nusxasi yoki — hech narsa qilinmagan bo'lsa — manba.
  /// Hali tayyor emas — null.
  DocScanPage? get baseImage {
    final base = edit.base;
    final r = render;
    if (r != null && r.edit.base == base) return r.basePage;
    final plain = ReviewPage(key: key, scan: scan, edit: base);
    return plain.processed ? null : plain.source;
  }

  /// Natija tayyor (yoki tayyorlash shart emas, yoki tayyorlab bo'lmadi).
  bool get ready => !processed || render?.edit == edit || failed == edit;

  /// Hozir tayyorlanmoqda (to'rda kichik aylana).
  bool get pending => !ready;

  /// Ko'rsatiladigan (va PDF'ga yoziladigan) rasm: tayyor natija, bo'lmasa manba.
  DocScanPage get image {
    final r = render;
    if (r != null && r.edit == edit) return r.page;
    return source;
  }

  ScanPdfPage get pdf => ScanPdfPage(path: image.path, turns: turns);

  ReviewPage copyWith({
    int? turns,
    ScanEdit? edit,
    ScanRender? render,
    ScanEdit? failed,
    bool clearFailed = false,
    List<ScanEdit>? undo,
    List<ScanEdit>? redo,
  }) => ReviewPage(
    key: key,
    scan: scan,
    turns: turns ?? this.turns,
    edit: edit ?? this.edit,
    render: render ?? this.render,
    failed: clearFailed ? null : (failed ?? this.failed),
    undo: undo ?? this.undo,
    redo: redo ?? this.redo,
  );

  /// [next] tahrirga o'tadi, eskisi tarixga yoziladi ("Qaytarish" tozalanadi).
  ReviewPage recorded(ScanEdit next) {
    if (next == edit) return this;
    final past = [...undo, edit];
    if (past.length > historyDepth) past.removeAt(0);
    return copyWith(edit: next, undo: List.unmodifiable(past), redo: const []);
  }
}

/// Hozir bajarilayotgan ish (tugmalar nofaol).
enum ReviewTask { none, adding, building, saving, exporting }

/// Bir martalik xabar turi.
enum ReviewNoticeKind { dropped, scanError, buildFailed, saveFailed, renderFailed, exportFailed }

/// Bir martalik xabar ([seq] — bir xil xabar qayta chiqsin).
@immutable
class ReviewNotice {
  const ReviewNotice(this.kind, this.seq, {this.error});

  final ReviewNoticeKind kind;
  final int seq;
  final DocScanException? error;

  @override
  bool operator ==(Object other) => other is ReviewNotice && other.seq == seq;

  @override
  int get hashCode => seq.hashCode;
}

/// O'chirilgan sahifa ("Qaytarish" uchun): sahifa va uning joyi.
@immutable
class RemovedPage {
  const RemovedPage(this.page, this.index, this.number);

  final ReviewPage page;
  final int index;

  /// Ko'rsatiladigan raqami (1 dan).
  final int number;
}

/// Ko'rib chiqish sahifasining holati.
@immutable
class ScanReviewState {
  const ScanReviewState({
    this.pages = const [],
    this.pending = 0,
    this.task = ReviewTask.none,
    this.failure,
    this.notice,
    this.revision = 0,
  });

  final List<ReviewPage> pages;

  /// Skanerdan kutilayotgan varaqlar (skelet).
  final int pending;
  final ReviewTask task;

  /// Birinchi varaqlar kelmadi (skaner/yozish xatosi) — bo'sh holatda sababi.
  final DocScanException? failure;
  final ReviewNotice? notice;

  /// Sahifalar yoki ularning rasmlari o'zgarganda oshadi (ko'rish uchun
  /// yig'ilgan PDF eskirdi).
  final int revision;

  int get count => pages.length;
  bool get busy => task != ReviewTask.none;
  bool get waiting => pending > 0;

  /// Tahriri hali tayyorlanayotgan sahifalar.
  int get processing => pages.where((p) => p.pending).length;

  /// Yana nechta sahifa qo'shsa bo'ladi.
  int get room => ScanLimits.maxPages - pages.length - pending;
  bool get full => room <= 0;
  bool get canAdd => !full && !busy && !waiting;
  bool get canExport => pages.isNotEmpty && !busy && !waiting;

  /// PDF hajmi (oldindan, ≈ bayt): JPEG'lar o'zi joylanadi.
  int get estimateBytes => ScanPdfWriter.estimateBytes(pages.map((p) => p.image.bytes));

  int indexOf(int key) => pages.indexWhere((p) => p.key == key);

  ReviewPage? pageOf(int key) {
    final i = indexOf(key);
    return i < 0 ? null : pages[i];
  }

  ScanReviewState copyWith({
    List<ReviewPage>? pages,
    int? pending,
    ReviewTask? task,
    DocScanException? failure,
    bool clearFailure = false,
    ReviewNotice? notice,
    int? revision,
  }) => ScanReviewState(
    pages: pages ?? this.pages,
    pending: pending ?? this.pending,
    task: task ?? this.task,
    failure: clearFailure ? null : (failure ?? this.failure),
    notice: notice ?? this.notice,
    revision: revision ?? this.revision,
  );
}
