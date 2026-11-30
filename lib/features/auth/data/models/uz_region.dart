/// Ro'yxatdan o'tishdagi viloyatlar — 14 ta (2026-11-18, foydalanuvchi qarori:
/// "umumiy 14 ta bo'lishi kerak"), shu tartibda: Toshkent shahri, keyin
/// o'zbekcha alifbo bo'yicha. Nomi ekranda — `GET /regions` dan
/// (`regionLabelOf`), backendga kalit (`region`) yuboriladi.
///
/// Kalitlar — backendning 14 ta qat'iy kaliti (2026-11-21, MOBILE §4; yadroda
/// `regionKeyOrder` bilan bir xil). Boshqa qiymat — 422 `region_invalid`.
enum UzRegion {
  tashkent('tashkent'),
  andijan('andijan'),
  bukhara('bukhara'),
  fergana('fergana'),
  jizzakh('jizzakh'),
  namangan('namangan'),
  navoi('navoi'),
  kashkadarya('kashkadarya'),
  karakalpakstan('karakalpakstan'),
  samarkand('samarkand'),
  syrdarya('syrdarya'),
  surkhandarya('surkhandarya'),
  tashkentRegion('tashkent_region'),
  khorezm('khorezm');

  const UzRegion(this.wire);

  /// Backendga yuboriladigan qiymat.
  final String wire;

  /// Kalitdan ([wire]); noma'lum yoki bo'sh — null.
  static UzRegion? fromWire(String? value) {
    final v = (value ?? '').trim();
    for (final r in values) {
      if (r.wire == v) return r;
    }
    return null;
  }
}
