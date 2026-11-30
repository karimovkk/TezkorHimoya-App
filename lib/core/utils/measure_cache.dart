import 'package:flutter/painting.dart' show PaintingBinding;

/// Matn o'lchovlari keshi (2026-11-21, iPhone 11 Pro'da surishdagi qotish):
/// bir xil matn, shrift, en va matn kattaligi uchun `TextPainter` natijasi
/// doim bir xil. Ro'yxatda qayta qurilgan karta (surib qaytarilganda,
/// provayder yangilanganda, to'r o'zi hisoblagan qiymatni karta yana
/// so'raganda) matnni qayta-qayta o'lchamaydi — natija shu yerdan olinadi.
///
/// Kalit — natijaga ta'sir qiladigan hamma narsa (matn, `TextStyle`, en,
/// `TextScaler`, yo'nalish va h.k.; Dart yozuvi — `(a, b, c)` — tayyor
/// tenglik bilan). Eng uzoq ishlatilmagani chiqariladi ([capacity]); yangi
/// shrift yuklansa yoki tizim shriftlari o'zgarsa — hammasi tozalanadi.
class MeasureCache<K extends Object, V extends Object> {
  MeasureCache({this.capacity = 512});

  final int capacity;
  // Dart `Map` literali — kiritilish tartibini saqlaydi (eng eskisi birinchi).
  final _entries = <K, V>{};
  bool _listening = false;

  /// [key] natijasi: keshda bo'lsa — o'sha, bo'lmasa [compute] bilan.
  V get(K key, V Function() compute) {
    _listen();
    final hit = _entries.remove(key);
    if (hit != null) {
      _entries[key] = hit;
      return hit;
    }
    final value = compute();
    _entries[key] = value;
    if (_entries.length > capacity) _entries.remove(_entries.keys.first);
    return value;
  }

  int get length => _entries.length;

  void clear() => _entries.clear();

  void _listen() {
    if (_listening) return;
    _listening = true;
    PaintingBinding.instance.systemFonts.addListener(clear);
  }
}
