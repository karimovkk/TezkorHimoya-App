/// Mijozning "Holat tafsilotlari" va "Izoh"i. 2026-11-28 dan backend ikkalasini alohida saqlaydi
/// (`situation` va `notes`, backend 2026-11-27 javobi). Undan oldin ilova ikkalasini bitta `notes` ga sarlavha
/// bilan yozardi; backend shu aniq ko'rinishdagi yozuvlarni ko'chiradi, ko'chmay qolgani (masalan, 4000 dan uzun)
/// mijoz kartasida shu yerdan ajratib ko'rsatiladi. Sarlavhalar doim o'zbekcha (eski backend matni shunday).
abstract final class ClientNotes {
  static const situationHead = 'Holat tafsilotlari:';
  static const notesHead = 'Izoh:';

  /// `notes` matnidan holat va izoh: sarlavhasiz matn — butunlay izoh.
  static ({String situation, String notes}) parse(String text) {
    final t = text.trim();
    if (!t.startsWith(situationHead)) return (situation: '', notes: t);
    final body = t.substring(situationHead.length);
    final at = body.indexOf('\n\n$notesHead');
    if (at < 0) return (situation: body.trim(), notes: '');
    return (situation: body.substring(0, at).trim(), notes: body.substring(at + 2 + notesHead.length).trim());
  }

  /// Kartada ko'rsatiladigan holat va izoh: alohida `situation` bo'lsa — u va `notes` o'zi; bo'lmasa — eski
  /// sarlavhali `notes` ajratiladi.
  static ({String situation, String notes}) of({required String situation, required String notes}) {
    if (situation.trim().isNotEmpty) return (situation: situation.trim(), notes: notes.trim());
    return parse(notes);
  }
}
