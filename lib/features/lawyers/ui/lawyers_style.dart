/// Mutaxassislar bo'limi ekranlari uchun umumiy ko'rinish yordamchilari:
/// animatsiya davomiyligi, yo'nalish belgilari, reyting rangi, "ko'tarilgan"
/// sirt (kulrang fondagi oq element).
library;

import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';

/// Animatsiya davomiyligi: "Harakatni kamaytirish" yoqilsa — 0.
Duration motionOf(BuildContext context, [Duration d = const Duration(milliseconds: 220)]) =>
    MediaQuery.disableAnimationsOf(context) ? Duration.zero : d;

/// Huquqiy yo'nalish belgisi ('' — "Barchasi").
IconData legalAreaIcon(String key) => switch (key) {
  'labor' => AppIcons.work,
  'family' => AppIcons.family,
  'property' => AppIcons.home,
  'traffic' => AppIcons.carCrash,
  'business' => AppIcons.organization,
  'inheritance' => AppIcons.policy,
  'criminal' => AppIcons.shield,
  'consumer' => AppIcons.store,
  _ => AppIcons.dashboard,
};

/// Kategoriya belgisi rasmi (2026-11-18): `assets/images/categories/<kalit>.png`
/// — "Xizmatlar" belgilari uslubida, bir rangli, tema ko'kiga bo'yaladi.
String categoryImage(String key) => 'assets/images/categories/$key.png';

/// Huquqiy yo'nalish (bosh sahifa kaliti) belgisi rasmi — zaxira yo'l uchun.
String legalAreaImage(String key) => 'assets/images/services/$key.png';

/// Kategoriya rasmi yuklanmasa — mos Phosphor belgisi (kalit bo'yicha),
/// noma'lum kategoriyaga — umumiy belgi.
IconData categoryIcon(String key) => switch (key) {
  'uy_joy_va_kochmas_mulk' => AppIcons.duoHouse,
  'jinoyat_ishlari' => AppIcons.duoShield,
  'meros' => AppIcons.duoScroll,
  'shoshilinch_yordam_sos' => AppIcons.duoSiren,
  'yuridik_maslahat' => AppIcons.duoChatText,
  'oila_nikoh_va_ajrashish' => AppIcons.duoFamily,
  'er_uchastkalari' => AppIcons.mapTrifold,
  'uy_buzilishi_va_kompensasiya' => AppIcons.duoBuildings,
  'qarz_va_pul_undirish' => AppIcons.duoWallet,
  'bank_kredit_va_sug_urta' => AppIcons.duoBank,
  'mib_va_majburiy_ijro' => AppIcons.duoGavel,
  'mehnat_va_ish_haqi' => AppIcons.duoBriefcase,
  'avtomobil_va_avariya' => AppIcons.duoCar,
  'xaridor_va_istemolchi_huquqlari' => AppIcons.duoTag,
  'davlat_organlari_va_jarimalar' => AppIcons.duoDocument,
  'pasport_propiska_va_migrasiya' => AppIcons.duoIdCard,
  'pensiya_va_nafaqa' => AppIcons.duoClock,
  'tibbiyot_va_bemor_huquqlari' => AppIcons.heartFill,
  'talim_va_talabalar' => AppIcons.duoCertificate,
  'harbiy_xizmat' => AppIcons.duoShieldCheck,
  'shan_tuhmat_va_shaxsiy_malumotlar' => AppIcons.duoLock,
  'sud_va_nizolarni_hal_qilish' => AppIcons.duoScales,
  'hujjat_tayyorlash_va_apostil' => AppIcons.duoDocument,
  'biznes_yoki_tashkilot_ochish_va_yopish' => AppIcons.duoBriefcaseMetal,
  'sheriklar_ulush_va_korporativ_masalalar' => AppIcons.duoHandshake,
  'biznes_shartnomalari_va_tenderlar' => AppIcons.duoFolder,
  'xodimlar_va_kadrlar_ish_beruvchi_uchun' => AppIcons.duoUsers,
  'soliq_masalalari' => AppIcons.duoCard,
  'lisenziya_ruxsatnoma_va_tekshiruvlar' => AppIcons.duoSealCheck,
  'tashqi_savdo_va_bojxona' => AppIcons.duoGlobe,
  'brend_va_intellektual_mulk' => AppIcons.duoLightbulb,
  'it_startap_va_onlayn_biznes' => AppIcons.duoDesktop,
  'korxonalar_uchun_doimiy_yuridik_xizmat' => AppIcons.duoCalendar,
  _ => AppIcons.duoScales,
};

/// Yulduzlar rangi (ogohlantirish ohangining matn rangi — "oltin").
Color ratingColor(ColorScheme cs) => AppColors.rating(cs);

/// Karta foniga [tint] ni [alpha] bilan qo'shib, to'liq (shaffof emas) rang
/// qiladi — `AppCard` soyasi ichidan ko'rinmasin.
Color tintOf(ThemeData theme, Color tint, double alpha) {
  final cs = theme.colorScheme;
  final base = theme.brightness == Brightness.dark ? cs.surfaceContainerLow : cs.surface;
  return Color.alphaBlend(tint.withValues(alpha: alpha), base);
}

/// Kulrang fon ustidagi oq element rangi (qorong'ida — ochroq sirt).
Color raisedColor(ThemeData theme) =>
    theme.brightness == Brightness.dark ? theme.colorScheme.surfaceContainerHigh : theme.colorScheme.surface;

/// Kulrang fon ustidagi oq element soyasi (qorong'ida — soyasiz).
List<BoxShadow>? raisedShadow(ThemeData theme) => theme.brightness == Brightness.dark
    ? null
    : [BoxShadow(color: theme.colorScheme.shadow.withValues(alpha: 0.06), blurRadius: 12, offset: const Offset(0, 4))];
