import 'dart:async';
import 'dart:io' show Platform;
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tezkor_himoya_app/features/scanner/data/edit/scan_marks.dart';
import 'package:tezkor_himoya_app/features/scanner/data/edit/scan_overlay.dart';
import 'package:tezkor_himoya_app/features/scanner/data/scan_filter.dart';
import 'package:tezkor_himoya_app/features/scanner/data/scan_image_ops.dart';
import 'package:tezkor_himoya_app/features/scanner/logic/scan_review_state.dart';

/// Filtr tanlanganda darhol ko'rinadigan natija: kesilgan sahifa (o'rta
/// o'lchamda), tanlangan filtr bilan, va har filtrning kichik eskizi.
class ScanPreviewSet {
  const ScanPreviewSet({required this.cropped, required this.preview, required this.thumbs});

  /// Kesilgan, filtrsiz (keyingi filtrlar shundan hisoblanadi).
  final ScanPixels cropped;
  final ScanPixels preview;
  final Map<ScanFilter, ScanPixels> thumbs;
}

/// Jonli ko'rinish hisoblari: rasmni telefonning o'z dekoderi bilan kichraytirib
/// o'qish, kesish va filtrlar — fon isolate'da ([ScanImageOps]), natija —
/// `ui.Image`. Testlarda soxtasi ([scanPreviewEngineProvider]).
class ScanPreviewEngine {
  ScanPreviewEngine({bool? inline}) : _inline = inline ?? Platform.environment.containsKey('FLUTTER_TEST');

  final bool _inline;

  /// Ko'rinish o'lchami (uzun tomoni, piksel) va eskiz o'lchami.
  static const previewSide = 1600;
  static const thumbSide = 240;

  Future<T> _run<T>(T Function() job) => _inline ? Future.sync(job) : Isolate.run(job);

  /// [path] rasmi, uzun tomoni ≤ [maxSide] (RGBA).
  Future<ScanPixels> load(String path, {int maxSide = previewSide}) async {
    final buffer = await ui.ImmutableBuffer.fromFilePath(path);
    ui.ImageDescriptor? descriptor;
    ui.Codec? codec;
    try {
      descriptor = await ui.ImageDescriptor.encoded(buffer);
      final w = descriptor.width, h = descriptor.height;
      final k = math.min(1.0, maxSide / math.max(1, math.max(w, h)));
      codec = await descriptor.instantiateCodec(
        targetWidth: math.max(1, (w * k).round()),
        targetHeight: math.max(1, (h * k).round()),
      );
      final image = (await codec.getNextFrame()).image;
      try {
        final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
        if (data == null) throw StateError('no pixels');
        return ScanPixels(image.width, image.height, 4, data.buffer.asUint8List());
      } finally {
        image.dispose();
      }
    } finally {
      codec?.dispose();
      descriptor?.dispose();
      buffer.dispose();
    }
  }

  /// Kesish ([quad] — 0…1, [base] ga nisbatan), tanlangan filtr (va
  /// tiniqlik — [detail]) va eskizlar.
  Future<ScanPreviewSet> build(ScanPixels base, {List<double>? quad, required ScanFilter filter, double detail = 0}) =>
      _run(() => compose(base, quad: quad, filter: filter, detail: detail));

  /// Kesilgan rasmga boshqa filtr (va tiniqlik).
  Future<ScanPixels> refilter(ScanPixels cropped, ScanFilter filter, {double detail = 0}) =>
      _run(() => filtered(cropped, filter, detail: detail));

  /// Piksellar → `ui.Image`.
  Future<ui.Image> image(ScanPixels px) async {
    final rgba = px.channels == 4 ? px.data : _rgba(px);
    final buffer = await ui.ImmutableBuffer.fromUint8List(rgba);
    final descriptor = ui.ImageDescriptor.raw(
      buffer,
      width: px.width,
      height: px.height,
      pixelFormat: ui.PixelFormat.rgba8888,
    );
    try {
      final codec = await descriptor.instantiateCodec();
      try {
        return (await codec.getNextFrame()).image;
      } finally {
        codec.dispose();
      }
    } finally {
      descriptor.dispose();
      buffer.dispose();
    }
  }

  static Uint8List _rgba(ScanPixels px) {
    final n = px.width * px.height;
    final out = Uint8List(n * 4);
    for (var i = 0, j = 0; i < n; i++, j += 3) {
      out[i * 4] = px.data[j];
      out[i * 4 + 1] = px.data[j + 1];
      out[i * 4 + 2] = px.data[j + 2];
      out[i * 4 + 3] = 255;
    }
    return out;
  }

  /// Sinxron (isolate ichida): kesish, filtr va eskizlar.
  static ScanPreviewSet compose(ScanPixels base, {List<double>? quad, required ScanFilter filter, double detail = 0}) {
    var cropped = base;
    if (quad != null && quad.length == 8) {
      final q = [for (var i = 0; i < 8; i++) quad[i] * (i.isEven ? base.width : base.height)];
      final size = ScanImageOps.warpSize(q, maxSide: previewSide);
      cropped = ScanImageOps.warp(base, q, size.width, size.height);
    }
    final small = ScanImageOps.downscale(cropped, thumbSide);
    return ScanPreviewSet(
      cropped: cropped,
      preview: filtered(cropped, filter, detail: detail),
      thumbs: {for (final f in ScanFilter.values) f: filtered(small, f)},
    );
  }

  static ScanPixels filtered(ScanPixels src, ScanFilter filter, {double detail = 0}) {
    if (filter == ScanFilter.original && detail <= 0) return src;
    final copy = ScanPixels(src.width, src.height, src.channels, Uint8List.fromList(src.data));
    ScanImageOps.apply(copy, filter);
    if (detail > 0) ScanImageOps.adjust(copy, ScanAdjust(detail: detail));
    return copy;
  }
}

final scanPreviewEngineProvider = Provider<ScanPreviewEngine>((ref) => ScanPreviewEngine());

/// Sahifa tahrirlanayotganda (filtr paneli ochiq) jonli ko'rinish: tanlangan
/// filtr bilan sahifa (o'rta o'lchamda — to'liq natija fonda tayyorlanguncha)
/// va 5 ta filtr eskizi. Bir vaqtda bitta sahifa; eski so'rov javobi
/// tashlanadi; rasmlar almashganda va yopilganda bo'shatiladi.
class ScanLivePreview extends ChangeNotifier {
  ScanLivePreview(this._engine);

  final ScanPreviewEngine _engine;
  int _seq = 0;
  bool _disposed = false;

  int? _key;
  String? _source;
  ScanPixels? _cropped;
  ScanEdit? _edit;
  ui.Image? _preview;
  ScanPixels? _previewPx;
  final _thumbs = <ScanFilter, ui.Image>{};

  /// Jonli ko'rinish hisoblaydigan qismi: kesish, filtr va tiniqlik (yorqinlik
  /// va kontrast ekranda rang matritsasi bilan, belgilar — ustidan chiziladi).
  static ScanEdit keyOf(ScanEdit edit) => ScanEdit(
    crop: edit.crop,
    filter: edit.filter,
    overlay: edit.adjust.detail > 0 ? ScanOverlay(adjust: ScanAdjust(detail: edit.adjust.detail)) : ScanOverlay.empty,
  );

  /// [key] sahifasining [edit] tahriri uchun tayyor ko'rinish (bo'lmasa null).
  /// Belgilar, yorqinlik va kontrast unda yo'q ([keyOf]).
  ui.Image? previewFor(int key, ScanEdit edit) => _key == key && _edit == keyOf(edit) ? _preview : null;

  /// O'sha ko'rinishning piksellari (o'chirg'ich uchun qog'oz rangi).
  ScanPixels? pixelsFor(int key, ScanEdit edit) => _key == key && _edit == keyOf(edit) ? _previewPx : null;

  /// [key] sahifasi eskizi (hali yo'q — null).
  ui.Image? thumb(int key, ScanFilter f) => _key == key ? _thumbs[f] : null;

  /// [page] uchun hisoblaydi (manba yoki kesish o'zgargan bo'lsa — hammasi,
  /// faqat filtr o'zgargan bo'lsa — ko'rinishning o'zi).
  Future<void> show(ReviewPage page) async {
    if (_disposed) return;
    final edit = keyOf(page.edit);
    if (_key == page.key && _edit == edit && _preview != null) return;
    final seq = ++_seq;
    final src = page.renderSource;
    final quad = edit.warps ? edit.crop!.toList() : null;
    final source = '${page.key}\u0000${src.path}\u0000${quad?.join(',')}';
    try {
      final cropped = _cropped;
      if (_key == page.key && _source == source && cropped != null) {
        final px = await _engine.refilter(cropped, edit.filter, detail: edit.adjust.detail);
        if (_stale(seq)) return;
        final image = await _engine.image(px);
        if (_stale(seq)) {
          image.dispose();
          return;
        }
        _preview?.dispose();
        _preview = image;
        _previewPx = px;
        _edit = edit;
        notifyListeners();
        return;
      }
      final base = await _engine.load(src.path);
      if (_stale(seq)) return;
      final set = await _engine.build(base, quad: quad, filter: edit.filter, detail: edit.adjust.detail);
      if (_stale(seq)) return;
      final preview = await _engine.image(set.preview);
      final thumbs = <ScanFilter, ui.Image>{};
      for (final e in set.thumbs.entries) {
        thumbs[e.key] = await _engine.image(e.value);
      }
      if (_stale(seq)) {
        preview.dispose();
        for (final t in thumbs.values) {
          t.dispose();
        }
        return;
      }
      _clear();
      _key = page.key;
      _source = source;
      _cropped = set.cropped;
      _edit = edit;
      _preview = preview;
      _previewPx = set.preview;
      _thumbs.addAll(thumbs);
      notifyListeners();
    } catch (_) {
      // Ko'rinish bo'lmasa — sahifa fonda tayyorlangan natija bilan ko'rinadi.
    }
  }

  bool _stale(int seq) => _disposed || seq != _seq;

  void _clear() {
    _preview?.dispose();
    _preview = null;
    _previewPx = null;
    for (final t in _thumbs.values) {
      t.dispose();
    }
    _thumbs.clear();
    _cropped = null;
    _key = null;
    _source = null;
    _edit = null;
  }

  @override
  void dispose() {
    _disposed = true;
    _clear();
    super.dispose();
  }
}
