import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_source.dart';

/// Bitta rasm (JPEG/PNG/WebP) hujjat ko'ruvchisida — bitta "varaq": eni A4
/// ([pageWidthPt]), balandligi rasm nisbatida. Varaq so'ralgan enda, lekin
/// [maxWidthPx] dan katta qilinmay chiziladi (iPhone 11 Pro xotirasi: 12 MP
/// surat to'liq ochilmaydi).
///
/// [decode] faqat o'lchamni o'qiydi (tez) — buzilgan rasm shu yerda xato beradi
/// (chaqiruvchi tizim ilovasiga o'tadi). Egasi — ko'ruvchi.
class ImageFilePages implements DocPageImages {
  ImageFilePages._(this._bytes, this._width, this._height);

  static const maxWidthPx = 2400;
  static const pageWidthPt = 595.0;

  final Uint8List _bytes;
  final int _width;
  final int _height;

  /// Rasm o'lchami (piksel).
  int get width => _width;
  int get height => _height;

  /// Rasmni o'qiydi (faqat sarlavhasi). O'qib bo'lmasa — xato.
  static Future<ImageFilePages> decode(Uint8List bytes) async {
    final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
    final ui.ImageDescriptor d;
    try {
      d = await ui.ImageDescriptor.encoded(buffer);
    } finally {
      buffer.dispose();
    }
    final w = d.width;
    final h = d.height;
    d.dispose();
    if (w <= 0 || h <= 0) throw const FormatException('image');
    return ImageFilePages._(bytes, w, h);
  }

  @override
  int get pageCount => 1;

  @override
  ui.Size pageSizePt(int index) => ui.Size(pageWidthPt, pageWidthPt * _height / _width);

  @override
  Future<ui.Image> render(int index, double widthPx) async {
    final target = math.max(1, math.min(widthPx.round(), math.min(maxWidthPx, _width)));
    final codec = await ui.instantiateImageCodec(_bytes, targetWidth: target);
    try {
      return (await codec.getNextFrame()).image;
    } finally {
      codec.dispose();
    }
  }

  @override
  void dispose() {}
}
