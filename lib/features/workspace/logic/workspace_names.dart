/// Fayl va papka nomlari, hajm yozuvi.
abstract final class WorkspaceNames {
  /// Nom uzunligi chegarasi (papka va fayl).
  static const maxLength = 120;

  static const _nbsp = ' ';
  static const _zwsp = '​';

  /// Yozilgan nom: bo'shliqlar yig'iladi, boshqaruv belgilari va `/ \` olib tashlanadi.
  static String clean(String raw) {
    var s = raw.replaceAll(RegExp(r'[\u0000-\u001F\u007F/\\]'), ' ');
    s = s.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (s.length > maxLength) s = s.substring(0, maxLength).trim();
    return s;
  }

  /// Faylning yangi nomi: kengaytma yozilmagan bo'lsa — eskisi qo'shiladi
  /// (fayl turi buzilmasin). [ext] — eski kengaytma (nuqtasiz).
  static String withExtension(String name, String ext) {
    final n = clean(name);
    if (n.isEmpty || ext.isEmpty) return n;
    final lower = n.toLowerCase();
    if (lower.endsWith('.${ext.toLowerCase()}')) return n;
    return '$n.$ext';
  }

  /// Nomdagi kengaytmasiz qism uzunligi (tahrirlashda shu qism belgilanadi).
  static int baseLength(String name, String ext) {
    if (ext.isEmpty) return name.length;
    final suffix = '.${ext.toLowerCase()}';
    return name.toLowerCase().endsWith(suffix) ? name.length - suffix.length : name.length;
  }

  /// Ekrandagi nom: `_ . -` dan keyin ko'rinmas bo'linish joyi — uzun fayl
  /// nomi so'z o'rtasidan emas, shu joylardan o'raladi ("…" bilan kesilmaydi).
  static String breakable(String name) =>
      name.replaceAllMapped(RegExp(r'([_.\-,;)\]])(?=[^\s_.\-])'), (m) => '${m.group(1)}$_zwsp');

  /// Hajm: "820 B", "56 KB", "1.9 MB", "1.2 GB" (son va birlik bo'linmaydi).
  /// [units] — til birliklari (B, KB, MB, GB tartibida; ruschada "МБ"),
  /// [decimal] — o'nlik ajratgich (inglizchadan boshqa tillarda vergul).
  static String size(int bytes, {List<String> units = const ['B', 'KB', 'MB', 'GB'], String decimal = '.'}) {
    const kb = 1024;
    final u = units.length == 4 ? units : const ['B', 'KB', 'MB', 'GB'];
    String n(String s) => decimal == '.' ? s : s.replaceAll('.', decimal);
    if (bytes <= 0) return '0$_nbsp${u[0]}';
    if (bytes < kb) return '$bytes$_nbsp${u[0]}';
    if (bytes < kb * kb) return '${(bytes / kb).round()}$_nbsp${u[1]}';
    if (bytes < kb * kb * kb) return '${n(_trim((bytes / (kb * kb)).toStringAsFixed(1)))}$_nbsp${u[2]}';
    return '${n(_trim((bytes / (kb * kb * kb)).toStringAsFixed(1)))}$_nbsp${u[3]}';
  }

  /// "1.0" → "1": butun son nolsiz.
  static String _trim(String s) => s.endsWith('.0') ? s.substring(0, s.length - 2) : s;
}
