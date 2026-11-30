import 'package:material_ui/material_ui.dart';

/// Matn uslublari.
///
/// - **Onest** — sarlavhalar, tugmalar va yorliqlar: geometrik shakli
///   logodagi "Tezkor Himoya" yozuviga mos.
/// - **Inter** — asosiy matn: telefon ekranida eng oson o'qiladigan
///   shriftlardan biri.
///
/// Ikkalasi ham o'zbek lotin va rus kirill harflarini to'liq qo'llaydi
/// (`assets/fonts/`, OFL litsenziyasi). Vidjetlar `Theme.of(context).textTheme`
/// dan foydalanadi.
abstract final class AppText {
  static const body = 'Inter';
  static const display = 'Onest';

  static TextTheme textTheme(TextTheme base, Color ink, Color muted) {
    final t = base.apply(bodyColor: ink, displayColor: ink, fontFamily: body);
    TextStyle? head(TextStyle? s, FontWeight w, [double spacing = 0]) =>
        s?.copyWith(fontFamily: display, fontWeight: w, letterSpacing: spacing);
    return t.copyWith(
      displayLarge: head(t.displayLarge, FontWeight.w700, -0.5),
      displayMedium: head(t.displayMedium, FontWeight.w700, -0.4),
      displaySmall: head(t.displaySmall, FontWeight.w700, -0.3),
      headlineLarge: head(t.headlineLarge, FontWeight.w700, -0.4),
      headlineMedium: head(t.headlineMedium, FontWeight.w700, -0.3),
      headlineSmall: head(t.headlineSmall, FontWeight.w700, -0.2),
      titleLarge: head(t.titleLarge, FontWeight.w700),
      titleMedium: head(t.titleMedium, FontWeight.w600),
      titleSmall: head(t.titleSmall, FontWeight.w600),
      labelLarge: head(t.labelLarge, FontWeight.w600, 0.1),
      labelMedium: t.labelMedium?.copyWith(fontWeight: FontWeight.w500),
      labelSmall: t.labelSmall?.copyWith(fontWeight: FontWeight.w500),
      bodySmall: t.bodySmall?.copyWith(color: muted),
    );
  }
}
