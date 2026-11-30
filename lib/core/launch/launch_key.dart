/// Ilovani tashqaridan ochish manzillari: ilova belgisini bosib turganda
/// chiqadigan tezkor menyu, bosh ekran vidjetlari, Siri / Shortcuts va Google
/// Assistant. Simdagi qiymat — enum nomi (`tezkorhimoya://open?to=sos`,
/// tezkor menyuda `qa_sos`).
///
/// Qaysi sahifa ochilishi rolga bog'liq — `launchRouteFor`
/// (`core/launch/launch_target.dart`).
enum LaunchKey {
  home,
  ai,
  sos,
  urgent,
  orders,
  chats,
  requests,
  cases,
  profile,
  onboarding,

  /// Advokat/yurist "Xizmatlarim" (2026-11-21: pastki menyu bo'limi va tezkor
  /// menyu bandi). Mijozda bunday bo'lim yo'q.
  services;

  /// Simdagi qiymatdan. Noma'lum yoki bo'sh — [home]: ilova shunchaki
  /// ochiladi, ochiq sahifa o'zgarmaydi (`resolveLaunch`).
  static LaunchKey parse(String? raw) => values.asNameMap()[raw] ?? home;
}
