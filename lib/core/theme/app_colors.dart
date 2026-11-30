import 'package:material_ui/material_ui.dart';

/// Brend ranglari — Tezkor Himoya logotipidan olingan (`design/logo/logo-icon.png`,
/// piksellar bo'yicha o'lchangan): ko'k `#0055F0` va qora-kulrang `#1C1C20`.
///
/// Vidjetlar ranglarni FAQAT `Theme.of(context).colorScheme` va [AppTone]
/// orqali oladi. Widget ichida `Color(0x...)` YOZILMAYDI — barcha ranglar
/// shu faylda.
abstract final class AppColors {
  // ── Tahlil grafiklari ("Natijalarim → Umumiy", 2026-11-25, egasi: "ranglari bilan har xil") ──
  /// Yangi buyurtmalar — amber.
  static const chartAmber = Color(0xFFF5A524);

  /// Jarayonda — brend ko'ki.
  static const chartBlue = Color(0xFF0055F0);

  /// Yakunlangan / yig'ilgan — yashil.
  static const chartGreen = Color(0xFF17B26A);

  /// Bekor qilingan — marjon qizil.
  static const chartRed = Color(0xFFF04438);

  /// Mijozlar — firuza.
  static const chartTeal = Color(0xFF0BA5A5);

  /// O'rtacha buyurtma — binafsha.
  static const chartViolet = Color(0xFF7A5AF8);

  /// Kutilayotgan summa — to'q sariq.
  static const chartOrange = Color(0xFFF97316);

  /// Tahlil boshi kartasi gradienti (to'q ko'kdan binafshaga).
  static const chartHero = [Color(0xFF0B3BAA), Color(0xFF0055F0), Color(0xFF6A4CF5)];

  // ── Brend ───────────────────────────────────────────────────────────
  /// Logodagi ko'k ("H" harfi va qalqon pastki qismi).
  static const brandBlue = Color(0xFF0055F0);

  /// Logodagi qora-kulrang ("T" harfi va qalqon yuqori qismi).
  static const brandInk = Color(0xFF1C1C20);

  // ── Yorug' tema ─────────────────────────────────────────────────────
  static const light = ColorScheme(
    brightness: Brightness.light,
    primary: brandBlue,
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: Color(0xFFDCE6FF),
    onPrimaryContainer: Color(0xFF00174D),
    secondary: brandInk,
    onSecondary: Color(0xFFFFFFFF),
    secondaryContainer: Color(0xFFE6E8EE),
    onSecondaryContainer: brandInk,
    // tertiary — "muvaffaqiyat" ohangi (yashil).
    tertiary: Color(0xFF1B7F4C),
    onTertiary: Color(0xFFFFFFFF),
    tertiaryContainer: Color(0xFFD5F2E1),
    onTertiaryContainer: Color(0xFF00391D),
    error: Color(0xFFD92D20),
    onError: Color(0xFFFFFFFF),
    errorContainer: Color(0xFFFDE5E3),
    onErrorContainer: Color(0xFF7A1009),
    surface: Color(0xFFFFFFFF),
    onSurface: brandInk,
    onSurfaceVariant: Color(0xFF5B5F6B),
    surfaceContainerLowest: Color(0xFFFFFFFF),
    surfaceContainerLow: Color(0xFFF6F7F9),
    surfaceContainer: Color(0xFFF1F3F6),
    surfaceContainerHigh: Color(0xFFEBEDF1),
    surfaceContainerHighest: Color(0xFFE4E7EC),
    outline: Color(0xFFC6CAD3),
    outlineVariant: Color(0xFFE2E5EA),
    shadow: Color(0xFF000000),
    scrim: Color(0xFF000000),
    inverseSurface: Color(0xFF2B2C31),
    onInverseSurface: Color(0xFFF2F3F5),
    inversePrimary: Color(0xFF9DB8FF),
    surfaceTint: Color(0x00000000),
  );

  /// Yorug' temada sahifa foni (kartalar oq — fon biroz kulrang).
  static const lightBackground = Color(0xFFF5F6F8);

  /// Asosiy (hero) karta va avatar gradienti: brend ko'kining ochroq ohangi →
  /// o'zi → to'qroq ohangi (temaga qarab `primary` dan hisoblanadi).
  static List<Color> heroGradient(ColorScheme s) => [
    Color.lerp(s.primary, const Color(0xFFFFFFFF), 0.16)!,
    s.primary,
    Color.lerp(s.primary, const Color(0xFF000000), 0.28)!,
  ];

  /// Yon menyu paneli (foydalanuvchi namunasi, 2026-11-15): to'liq brend
  /// ko'ki, pastga qarab to'qlashadi. Qorong'i temada — to'qroq ko'k (ko'zni
  /// qamashtirmasin).
  static List<Color> menuGradient(ColorScheme s) => s.brightness == Brightness.dark
      ? [Color.lerp(s.primary, const Color(0xFF000000), 0.42)!, Color.lerp(s.primary, const Color(0xFF000000), 0.66)!]
      : [s.primary, Color.lerp(s.primary, const Color(0xFF000000), 0.26)!];

  /// Illyustratsiya paneli (huquqiy yo'nalishlar kartasi): rasm ostidagi och
  /// ko'k fon — rasmning oq qismlari oq karta bilan qo'shilib ketmasin. Tepada
  /// biroz to'qroq, pastga qarab ochiladi; qorong'i temada — karta rangidan.
  static List<Color> artPanelGradient(ColorScheme s) => s.brightness == Brightness.dark
      ? [Color.lerp(s.surfaceContainerLow, s.primary, 0.24)!, Color.lerp(s.surfaceContainerLow, s.primary, 0.10)!]
      : [Color.lerp(s.surface, s.primary, 0.11)!, Color.lerp(s.surface, s.primary, 0.04)!];

  /// Karta burchagidagi "yangi" lentasi (foydalanuvchi namunasi, 2026-11-16 —
  /// "to'q qizil emas, ochroq qizil"): och marjon-qizil, ikkala temada bir xil,
  /// yozuvi oq.
  static const ribbon = Color(0xFFEE6B62);

  /// Ilova qulfi: ko'k panel ustidagi xato nuqtalari (noto'g'ri PIN-kod) —
  /// och marjon, ikkala temada bir xil; matn uchun emas.
  static const panelAlert = Color(0xFFFFB4AB);

  /// Ko'rsatkich (coach mark) va tanishtiruv oynasi orqasidagi xira qatlam:
  /// logodagi qora-kulrangga biroz ko'k aralashgan. Qorong'i temada sahifadan
  /// to'qroq (aks holda nishon atrofidan qorong'iroq bo'lib, "teskari" chiqadi).
  static Color coachScrim(ColorScheme s) => s.brightness == Brightness.dark
      ? Color.lerp(s.surface, const Color(0xFF000000), 0.7)!.withValues(alpha: 0.86)
      : Color.lerp(brandInk, s.primary, 0.14)!.withValues(alpha: 0.86);

  /// AI sahifasi ("tungi" ko'k) — qorong'i sxema, sirtlari brend ko'kiga moyil
  /// (kartalar va chiplar fonga singib ketadi).
  static final aiNightScheme = dark.copyWith(
    surface: Color.lerp(brandInk, dark.primary, 0.08),
    surfaceContainerLowest: Color.lerp(brandInk, dark.primary, 0.06),
    surfaceContainerLow: Color.lerp(brandInk, dark.primary, 0.11),
    surfaceContainer: Color.lerp(brandInk, dark.primary, 0.15),
    surfaceContainerHigh: Color.lerp(brandInk, dark.primary, 0.19),
    surfaceContainerHighest: Color.lerp(brandInk, dark.primary, 0.24),
    outlineVariant: Color.lerp(brandInk, dark.primary, 0.32),
  );
  static final aiNightBackground = Color.lerp(brandInk, dark.primary, 0.05)!;

  /// AI sahifasi foni ("tungi" ko'k; zarralar halqasi va oq-ko'k nurlarga mos):
  /// tepada deyarli qora-ko'k, pastga qarab brend ko'kiga moyil.
  static List<Color> aiNight(ColorScheme s) => [
    Color.lerp(brandInk, s.primary, 0.1)!,
    Color.lerp(brandInk, s.primary, 0.2)!,
    Color.lerp(brandInk, s.primary, 0.36)!,
  ];

  /// Tungi sahifadagi "shisha" karta: qora-kulrangga biroz ko'k aralashgan, yarim shaffof — fon nuri o'tib turadi.
  static Color nightCard(ColorScheme s) => Color.lerp(brandInk, s.primary, 0.16)!.withValues(alpha: 0.78);

  /// Tungi sahifaning pastki paneli — shaffof emas (ostidagi kartalar ko'rinmasin).
  static Color nightBar(ColorScheme s) => Color.lerp(brandInk, s.primary, 0.14)!;

  /// Yon menyu ochiqligida orqa fonni xiralashtiruvchi parda — panel rangiga
  /// moyil to'q ko'k.
  static Color menuScrim(ColorScheme s) => Color.lerp(s.primary, const Color(0xFF000000), 0.62)!.withValues(alpha: 0.5);

  /// Qo'ng'iroq ekrani foni (qorong'i tema sxemasidan): yuqorida brend ko'kiga
  /// moyil, pastga qarab to'qlashadi.
  static List<Color> callGradient(ColorScheme s) => [
    Color.lerp(s.surface, s.primary, 0.32)!,
    s.surface,
    Color.lerp(s.surface, const Color(0xFF000000), 0.45)!,
  ];

  /// Reyting yulduzlari: oltin (palitrada boshqa oltin yo'q; yulduz yonida
  /// doim raqam turadi, shuning uchun bezak rangi).
  static Color rating(ColorScheme s) =>
      s.brightness == Brightness.dark ? const Color(0xFFFFC857) : const Color(0xFFF5A524);

  /// Avatar (bosh harflar) gradienti.
  static List<Color> avatarGradient(ColorScheme s) => [
    Color.lerp(s.primary, const Color(0xFFFFFFFF), 0.25)!,
    s.primary,
  ];

  // ── Qorong'i tema ───────────────────────────────────────────────────
  static const dark = ColorScheme(
    brightness: Brightness.dark,
    primary: Color(0xFF3B74FF),
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: Color(0xFF0F2D6B),
    onPrimaryContainer: Color(0xFFDCE6FF),
    secondary: Color(0xFFE4E6EB),
    onSecondary: brandInk,
    secondaryContainer: Color(0xFF2C2E35),
    onSecondaryContainer: Color(0xFFE4E6EB),
    tertiary: Color(0xFF5FD49A),
    onTertiary: Color(0xFF00391D),
    tertiaryContainer: Color(0xFF12452C),
    onTertiaryContainer: Color(0xFFC9F5DC),
    error: Color(0xFFFF8A80),
    onError: Color(0xFF4A0A05),
    errorContainer: Color(0xFF5C1610),
    onErrorContainer: Color(0xFFFFDAD5),
    surface: Color(0xFF131316),
    onSurface: Color(0xFFEDEEF2),
    onSurfaceVariant: Color(0xFFA7ABB6),
    surfaceContainerLowest: Color(0xFF0E0E11),
    surfaceContainerLow: Color(0xFF18191D),
    surfaceContainer: Color(0xFF1C1D22),
    surfaceContainerHigh: Color(0xFF232429),
    surfaceContainerHighest: Color(0xFF2B2C32),
    outline: Color(0xFF4A4D57),
    outlineVariant: Color(0xFF33353C),
    shadow: Color(0xFF000000),
    scrim: Color(0xFF000000),
    inverseSurface: Color(0xFFEDEEF2),
    onInverseSurface: brandInk,
    inversePrimary: brandBlue,
    surfaceTint: Color(0x00000000),
  );

  /// Qorong'i temada sahifa foni.
  static const darkBackground = Color(0xFF131316);

  /// Kirish animatsiyasi foni — temadan qat'i nazar oq (foydalanuvchi qarori).
  static const introBackground = Color(0xFFFFFFFF);

  // ── Qo'ng'iroq ekranlari (2026-11-21, egasi tanlagan "iPhone" uslubi) ──
  // Tasdiqlangan prototip: `test_preview/variants/call_v1/` (`CallV1Colors`).
  // Temadan qat'i nazar doim qorong'i. Qabul — YASHIL, rad / tugatish —
  // QIZIL: "faqat ko'k" qoidasidan yagona istisno (egasi qarori).

  /// "Qabul qilish" — iPhone'dagi qo'ng'iroq yashili.
  static const callAccept = Color(0xFF34C759);

  /// "Rad etish" / "Tugatish" — iPhone qizili.
  static const callDecline = Color(0xFFFF3B30);

  /// Javobsiz qo'ng'iroq belgisi, yozib olish nuqtasi.
  static const callMissed = Color(0xFFFF453A);

  /// Qo'ng'iroq ekranidagi oq (matn, belgi, tanlangan tugma).
  static const callOnDark = Color(0xFFFFFFFF);

  /// Soya, xiralashtirish, video ortidagi fon.
  static const callShade = Color(0xFF000000);

  /// Tanlangan (oq) tugma ichidagi belgi.
  static const callInk = brandInk;

  /// Fon: tepada brend ko'kiga moyil to'q ko'k, pastga qarab deyarli qora.
  static final callBackground = [
    Color.lerp(brandInk, dark.primary, 0.25)!,
    Color.lerp(brandInk, dark.primary, 0.06)!,
    Color.lerp(brandInk, callShade, 0.52)!,
  ];

  /// Avatar ortidagi yumshoq ko'k nur.
  static final callGlow = dark.primary.withValues(alpha: 0.3);

  /// Bosh harfli avatar: och ko'kdan brend ko'kiga.
  static final callAvatar = [
    Color.lerp(dark.primary, callOnDark, 0.34)!,
    dark.primary,
    Color.lerp(dark.primary, callShade, 0.18)!,
  ];

  /// Xira avatar (qo'ng'iroq tugagan).
  static final callAvatarDim = [Color.lerp(brandInk, callOnDark, 0.36)!, Color.lerp(brandInk, callOnDark, 0.22)!];

  /// "Shisha" tugma (oq, yarim shaffof).
  static final callGlass = callOnDark.withValues(alpha: 0.16);

  /// Qorong'i pastki oyna.
  static final callSheet = Color.lerp(brandInk, dark.primary, 0.1)!;

  /// Kapsulalar ("Qo'ng'iroqqa qaytish", ikkinchi qo'ng'iroq) — deyarli qora.
  static final callBanner = Color.lerp(brandInk, callShade, 0.3)!;

  /// Qorong'i fondagi ochroq ko'k (tanlov belgisi).
  static final callBlueOnDark = Color.lerp(dark.primary, callOnDark, 0.22)!;
}

/// Holat ohangi: chiplar, belgilar, bannerlar uchun.
enum AppTone { neutral, info, success, warning, danger }

extension AppToneColors on AppTone {
  /// Fon va matn ranglari — joriy tema yorug'ligiga qarab.
  (Color background, Color foreground) colors(ColorScheme s) {
    final dark = s.brightness == Brightness.dark;
    return switch (this) {
      AppTone.neutral =>
        dark ? (const Color(0xFF2B2C32), const Color(0xFFC9CCD4)) : (const Color(0xFFEEF0F3), const Color(0xFF4A4E59)),
      AppTone.info =>
        dark ? (const Color(0xFF13285A), const Color(0xFFA9C2FF)) : (const Color(0xFFE3ECFF), const Color(0xFF0041BD)),
      AppTone.success =>
        dark ? (const Color(0xFF12402A), const Color(0xFF8EE3B5)) : (const Color(0xFFDDF5E8), const Color(0xFF136B3F)),
      AppTone.warning =>
        dark ? (const Color(0xFF4A3305), const Color(0xFFFFD38A)) : (const Color(0xFFFFF1D6), const Color(0xFF8A5300)),
      AppTone.danger =>
        dark ? (const Color(0xFF5C1610), const Color(0xFFFFB4AB)) : (const Color(0xFFFDE5E3), const Color(0xFFB42318)),
    };
  }
}
