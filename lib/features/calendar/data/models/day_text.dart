/// `YYYY-MM-DD` (yoki shu bilan boshlanadigan ISO vaqt) → mahalliy kun
/// (vaqtsiz). Noto'g'ri sana (masalan, 31-fevral) — null, keyingi oyga
/// "toshib" ketmaydi.
DateTime? dayFromText(String text) {
  final m = RegExp(r'^(\d{4})-(\d{2})-(\d{2})').firstMatch(text.trim());
  if (m == null) return null;
  final y = int.parse(m.group(1)!);
  final mo = int.parse(m.group(2)!);
  final d = int.parse(m.group(3)!);
  if (mo < 1 || mo > 12 || d < 1 || d > 31) return null;
  final day = DateTime(y, mo, d);
  return day.month == mo ? day : null;
}
