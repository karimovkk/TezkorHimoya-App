/// Profil formalari tekshiruvlari (web `law/app/[locale]/portal/client/profile/page.tsx`).
///
/// Natija — xato TURI (matnni UI tanlaydi) yoki null.
library;

/// Ism / F.I.Sh. uzunligi.
const nameMaxLength = 80;

/// Email uzunligi.
const emailMaxLength = 120;

enum NameProblem { required, tooShort }

enum EmailProblem { invalid }

final _email = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$');

/// Ism majburiy, trim qilinganda kamida 2 belgi.
NameProblem? nameProblem(String raw) {
  final n = raw.trim();
  if (n.isEmpty) return NameProblem.required;
  if (n.length < 2) return NameProblem.tooShort;
  return null;
}

/// Email ixtiyoriy, lekin berilsa to'g'ri bo'lishi kerak.
EmailProblem? emailProblem(String raw) {
  final m = raw.trim();
  if (m.isEmpty) return null;
  return _email.hasMatch(m) ? null : EmailProblem.invalid;
}
