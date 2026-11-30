/// Kasbiy yo'nalishlar guruhi (web `lib/legalServices.ts`). Yorliqlar ARB'da.
class PracticeAreaGroup {
  const PracticeAreaGroup(this.key, this.areas, {this.advocateOnly = false, this.advocateOnlyAreas = const {}});

  /// Guruh kaliti (`family`, `criminal`, ...).
  final String key;

  /// Yo'nalish kalitlari (`family-divorce`, ...). Profilga shular yoziladi.
  final List<String> areas;

  /// Butun guruh faqat advokat uchun (yurist tanlay olmaydi).
  final bool advocateOnly;

  /// Guruh ochiq bo'lsa ham, faqat advokat uchun bo'lgan yo'nalishlar.
  final Set<String> advocateOnlyAreas;

  /// [advocate] tanlay oladigan yo'nalishlar.
  List<String> areasFor({required bool advocate}) {
    if (advocate) return areas;
    if (advocateOnly) return const [];
    return areas.where((a) => !advocateOnlyAreas.contains(a)).toList();
  }
}
