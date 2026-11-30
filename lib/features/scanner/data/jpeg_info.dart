import 'dart:typed_data';

/// JPEG fayl sarlavhasi: o'lcham, rang komponentlari va EXIF yo'nalishi —
/// PDF'ga JPEG'ni qayta siqmasdan (DCTDecode) joylash uchun yetarli.
class JpegInfo {
  const JpegInfo({
    required this.width,
    required this.height,
    required this.components,
    this.orientation = 1,
    this.adobe = false,
  });

  final int width;
  final int height;

  /// 1 — kulrang, 3 — rangli (YCbCr), 4 — CMYK.
  final int components;

  /// EXIF yo'nalishi (1…8; yo'q — 1).
  final int orientation;

  /// Adobe APP14 belgisi (CMYK JPEG'lar teskari saqlanadi — PDF'da `/Decode`).
  final bool adobe;

  /// EXIF yo'nalishi bo'yicha rasmni tik ko'rsatish uchun soat yo'nalishidagi
  /// chorak burilishlar (ko'zgu aksi e'tiborsiz): 6 → 1, 3 → 2, 8 → 3.
  int get exifTurns => switch (orientation) {
    3 || 4 => 2,
    5 || 6 => 1,
    7 || 8 => 3,
    _ => 0,
  };

  /// [bytes] JPEG bo'lmasa yoki sarlavhasi buzilgan bo'lsa — null.
  static JpegInfo? parse(Uint8List bytes) {
    final b = bytes;
    if (b.length < 4 || b[0] != 0xFF || b[1] != 0xD8) return null;
    var i = 2;
    var orientation = 1;
    var adobe = false;
    while (i + 3 < b.length) {
      if (b[i] != 0xFF) return null;
      // To'ldiruvchi 0xFF baytlar.
      while (i < b.length && b[i] == 0xFF) {
        i++;
      }
      if (i >= b.length) return null;
      final marker = b[i++];
      // Uzunliksiz markerlar: TEM, RST0–7.
      if (marker == 0x01 || (marker >= 0xD0 && marker <= 0xD7)) continue;
      if (marker == 0xD9 || marker == 0xDA) return null; // EOI / SOS — o'lcham topilmadi.
      if (i + 1 >= b.length) return null;
      final len = (b[i] << 8) | b[i + 1];
      if (len < 2 || i + len > b.length) return null;
      final start = i + 2;
      if (_isSof(marker)) {
        if (len < 8) return null;
        final height = (b[start + 1] << 8) | b[start + 2];
        final width = (b[start + 3] << 8) | b[start + 4];
        final components = b[start + 5];
        if (width <= 0 || height <= 0 || !(components == 1 || components == 3 || components == 4)) return null;
        return JpegInfo(width: width, height: height, components: components, orientation: orientation, adobe: adobe);
      }
      if (marker == 0xE1) {
        orientation = _exifOrientation(b, start, len - 2) ?? orientation;
      } else if (marker == 0xEE && len >= 7) {
        adobe = b[start] == 0x41 && b[start + 1] == 0x64 && b[start + 2] == 0x6F && b[start + 3] == 0x62;
      }
      i += len;
    }
    return null;
  }

  /// SOF markerlari (DHT `C4`, JPG `C8`, DAC `CC` dan tashqari `C0`–`CF`).
  static bool _isSof(int m) => m >= 0xC0 && m <= 0xCF && m != 0xC4 && m != 0xC8 && m != 0xCC;

  /// APP1 `Exif\0\0` ichidagi IFD0 dan Orientation (0x0112).
  static int? _exifOrientation(Uint8List b, int start, int length) {
    if (length < 14) return null;
    const exif = [0x45, 0x78, 0x69, 0x66, 0x00, 0x00];
    for (var k = 0; k < exif.length; k++) {
      if (b[start + k] != exif[k]) return null;
    }
    final tiff = start + 6;
    final end = start + length;
    final little = b[tiff] == 0x49 && b[tiff + 1] == 0x49;
    final big = b[tiff] == 0x4D && b[tiff + 1] == 0x4D;
    if (!little && !big) return null;
    int u16(int p) => little ? b[p] | (b[p + 1] << 8) : (b[p] << 8) | b[p + 1];
    int u32(int p) => little
        ? b[p] | (b[p + 1] << 8) | (b[p + 2] << 16) | (b[p + 3] << 24)
        : (b[p] << 24) | (b[p + 1] << 16) | (b[p + 2] << 8) | b[p + 3];
    if (tiff + 8 > end) return null;
    final ifd = tiff + u32(tiff + 4);
    if (ifd + 2 > end) return null;
    final count = u16(ifd);
    for (var e = 0; e < count; e++) {
      final p = ifd + 2 + e * 12;
      if (p + 12 > end) return null;
      if (u16(p) == 0x0112) {
        final v = u16(p + 8);
        return v >= 1 && v <= 8 ? v : null;
      }
    }
    return null;
  }
}
