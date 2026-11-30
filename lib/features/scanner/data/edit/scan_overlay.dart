import 'dart:math' as math;

import 'package:flutter/foundation.dart' show immutable, listEquals;

import 'package:tezkor_himoya_app/features/scanner/data/edit/scan_mark_geometry.dart';
import 'package:tezkor_himoya_app/features/scanner/data/edit/scan_marks.dart';

/// Sahifa ustidagi hamma tahrir qatlami (CamScanner'dagi "Tahrirlash",
/// 2026-11-24): «Sozlash» (yorqinlik, kontrast, tiniqlik), belgilar (imzo,
/// qalam, marker, matn, ramka, o'q, o'chirg'ich) va suv belgisi. Asl skan
/// o'zgarmaydi — qatlam istalgan payt o'zgartiriladi yoki olib tashlanadi.
///
/// Sof Dart, o'zgarmas (immutable) — isolate'ga ham o'tadi.
@immutable
class ScanOverlay {
  const ScanOverlay({this.adjust = ScanAdjust.none, this.marks = const [], this.watermark});

  static const empty = ScanOverlay();

  final ScanAdjust adjust;

  /// Chizilish tartibida (oxirgisi — eng ustida).
  final List<ScanMark> marks;
  final ScanWatermark? watermark;

  /// Belgilar yoki suv belgisi bor (piksellarga "pishiriladi").
  bool get hasMarks => marks.isNotEmpty || (watermark != null && !watermark!.isEmpty);

  bool get isEmpty => adjust.isNone && !hasMarks;

  /// Yangi belgi uchun id (sahifa ichida yagona).
  int get nextId => marks.fold<int>(0, (m, e) => math.max(m, e.id)) + 1;

  ScanMark? markOf(int id) {
    for (final m in marks) {
      if (m.id == id) return m;
    }
    return null;
  }

  ScanOverlay withAdjust(ScanAdjust a) => ScanOverlay(adjust: a, marks: marks, watermark: watermark);

  ScanOverlay withMarks(List<ScanMark> m) =>
      ScanOverlay(adjust: adjust, marks: List.unmodifiable(m), watermark: watermark);

  /// [w] — null bo'lsa suv belgisi olib tashlanadi.
  ScanOverlay withWatermark(ScanWatermark? w) =>
      ScanOverlay(adjust: adjust, marks: marks, watermark: w == null || w.isEmpty ? null : w);

  /// [mark] ni eng ustiga qo'shadi (id si o'zgarmaydi — chaqiruvchi [nextId] beradi).
  ScanOverlay added(ScanMark mark) => withMarks([...marks, mark]);

  /// [id] belgisini [change] bilan almashtiradi (yo'q bo'lsa — o'zi).
  ScanOverlay updated(int id, ScanMark Function(ScanMark) change) {
    if (markOf(id) == null) return this;
    return withMarks([for (final m in marks) m.id == id ? change(m) : m]);
  }

  ScanOverlay removed(int id) {
    if (markOf(id) == null) return this;
    return withMarks([
      for (final m in marks)
        if (m.id != id) m,
    ]);
  }

  /// Boshqa sahifaga ko'chirish uchun: [extra] belgilar shu qatlamdagi
  /// id'lar bilan to'qnashmasin — yangi id beriladi.
  ScanOverlay appended(Iterable<ScanMark> extra) {
    var id = nextId;
    return withMarks([...marks, for (final m in extra) m.withId(id++)]);
  }

  /// [x], [y] (0…1) nuqtadagi eng ustki belgi ([aspect] — sahifa bo'yi / eni,
  /// [slop] — sahifa eni ulushidagi qo'shimcha masofa — barmoq uchun).
  /// [where] — faqat shunday belgilar (masalan, faqat imzolar).
  int? hitTest(double x, double y, double aspect, {double slop = 0.02, bool Function(ScanMark)? where}) {
    final a = aspect <= 0 ? 1.0 : aspect;
    for (final m in marks.reversed) {
      if (where != null && !where(m)) continue;
      if (_hits(m, x, y, a, slop)) return m.id;
    }
    return null;
  }

  static bool _hits(ScanMark m, double x, double y, double a, double slop) {
    // Hammasi "eni birligida": y · aspect.
    final py = y * a;
    switch (m) {
      case ScanStroke s:
        final line = ScanMarkGeometry.flatten(s.points, 1, a, step: 0.01);
        return ScanMarkGeometry.polylineDistance(x, py, line) <= s.width / 2 + slop;
      case ScanShape s:
        final ax = s.x0, ay = s.y0 * a, bx = s.x1, by = s.y1 * a;
        if (s.kind == ScanShapeKind.arrow) {
          return ScanMarkGeometry.segmentDistance(x, py, ax, ay, bx, by) <= s.width / 2 + slop;
        }
        final l = math.min(ax, bx) - slop, r = math.max(ax, bx) + slop;
        final t = math.min(ay, by) - slop, b = math.max(ay, by) + slop;
        // Ramka va o'chirg'ich: ichida yoki chetida (kichik ramka butunligicha tanlansin).
        return x >= l && x <= r && py >= t && py <= b;
      case ScanPlacedMark p:
        // Burilgan to'rtburchak ichidami.
        final dx = x - p.cx, dy = py - p.cy * a;
        final c = math.cos(-p.angle), s = math.sin(-p.angle);
        final u = dx * c - dy * s, v = dx * s + dy * c;
        return u.abs() <= p.boxWidth() / 2 + slop && v.abs() <= p.boxHeight() / 2 + slop;
    }
  }

  @override
  bool operator ==(Object other) =>
      other is ScanOverlay && other.adjust == adjust && other.watermark == watermark && listEquals(other.marks, marks);

  @override
  int get hashCode => Object.hash(adjust, watermark, Object.hashAll(marks));
}

/// Tahrir paneli ochiq turgandagi qoralama: qatlam va uning "Ortga" /
/// "Qaytarish" tarixi. Panel yopilganda "Qo'llash" — [overlay] sahifaga
/// yoziladi, "Bekor qilish" — boshlang'ich holat qoladi.
///
/// Sudrash paytida har kadr [preview] bilan almashadi (tarixga yozilmaydi),
/// qo'yib yuborilganda [commit] — bitta qadam.
class ScanOverlayDraft {
  ScanOverlayDraft(this.initial) : _current = initial;

  /// Tarix chuqurligi.
  static const depth = 60;

  final ScanOverlay initial;
  ScanOverlay _current;
  ScanOverlay? _gestureStart;
  final _undo = <ScanOverlay>[];
  final _redo = <ScanOverlay>[];

  ScanOverlay get overlay => _current;
  bool get canUndo => _undo.isNotEmpty && _gestureStart == null;
  bool get canRedo => _redo.isNotEmpty && _gestureStart == null;
  bool get changed => _current != initial;

  /// Bitta qadam (tarixga yoziladi).
  void push(ScanOverlay next) {
    if (_gestureStart != null) {
      _current = next;
      return;
    }
    if (next == _current) return;
    _undo.add(_current);
    if (_undo.length > depth) _undo.removeAt(0);
    _redo.clear();
    _current = next;
  }

  /// Sudrash/chizish boshlandi.
  void begin() => _gestureStart ??= _current;

  /// Sudrash davomida (tarixga yozilmaydi).
  void preview(ScanOverlay next) {
    _gestureStart ??= _current;
    _current = next;
  }

  /// Sudrash tugadi: o'zgargan bo'lsa — bitta qadam.
  void commit() {
    final start = _gestureStart;
    _gestureStart = null;
    if (start == null || start == _current) return;
    _undo.add(start);
    if (_undo.length > depth) _undo.removeAt(0);
    _redo.clear();
  }

  /// Sudrash bekor (masalan, juda kichik shakl): boshlang'ich holat.
  void rollback() {
    final start = _gestureStart;
    _gestureStart = null;
    if (start != null) _current = start;
  }

  bool undo() {
    if (!canUndo) return false;
    _redo.add(_current);
    _current = _undo.removeLast();
    return true;
  }

  bool redo() {
    if (!canRedo) return false;
    _undo.add(_current);
    _current = _redo.removeLast();
    return true;
  }
}
