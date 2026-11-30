/// Ism yordamchilari — bosh sahifadagi "Jarayondagi ishlar" kartasi va
/// Buyurtmalar uchun umumiy (2026-11-20 gacha `features/home` da edi).
library;

final _idTail = RegExp(r'\s+(?=[0-9a-f]*[0-9])(?=[0-9a-f]*[a-f])[0-9a-f]{6,}$', caseSensitive: false);

/// Ism oxiridagi ID bo'lagini olib tashlaydi (web `labels.ts` → `personName`).
String personName(String? value) {
  final s = (value ?? '').trim();
  final out = s.replaceFirst(_idTail, '').trim();
  return out.isEmpty ? s : out;
}

/// Ismning birinchi ikki so'zining bosh harflari (web `lawyers.ts` → `initials`).
String initials(String name) {
  final b = StringBuffer();
  for (final w in name.split(' ')) {
    if (w.isEmpty) continue;
    b.write(String.fromCharCode(w.runes.first));
    if (b.length >= 2) break;
  }
  return b.toString().toUpperCase();
}
