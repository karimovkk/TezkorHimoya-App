import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_colors.dart';

/// Hujjat ko'ruvchisining shrifti va qog'oz ranglari. Varaq temadan qat'i
/// nazar oq (qorong'i rejimda ham — haqiqiy qog'oz kabi); "O'qish" rejimi esa
/// tema ranglarida. Ranglar brend palitrasidan ([AppColors]) hisoblanadi.
abstract final class DocPalette {
  /// PT Serif (ParaType Free Font License, `assets/fonts/PTSerif-*.ttf`):
  /// kirill (Ў Қ Ғ Ҳ) va yangi lotin (Ö Ğ Ş Ç ʼ) harflari bor.
  static const serif = 'PTSerif';

  /// PT Serif'da yo'q belgilar (amaldagi lotindagi ʻ — U+02BB) Inter'dan olinadi.
  static const fallback = ['Inter'];

  /// Varaq (doim oq).
  static const paper = Color(0xFFFFFFFF);

  /// Varaqdagi matn — logodagi qora-kulrang.
  static const ink = AppColors.brandInk;

  /// To'ldiriladigan joy matni — brend ko'ki.
  static const accent = AppColors.brandBlue;

  /// To'ldiriladigan joy foni (yumshoq ko'k) va ostidagi ingichka chiziq.
  static final fieldFill = AppColors.brandBlue.withValues(alpha: 0.09);
  static final fieldRule = AppColors.brandBlue.withValues(alpha: 0.5);

  /// Jadval chiziqlari.
  static final rule = AppColors.brandInk.withValues(alpha: 0.85);

  /// Varaqlar ostidagi "stol": yorug'da kulrang, qorong'ida eng to'q sirt.
  static Color desk(ColorScheme cs) =>
      cs.brightness == Brightness.dark ? cs.surfaceContainerLowest : cs.surfaceContainerHigh;

  /// "O'qish" rejimidagi to'ldiriladigan joy: matn, fon va chiziq.
  static Color readingField(ColorScheme cs) =>
      cs.brightness == Brightness.dark ? Color.lerp(cs.primary, cs.onSurface, 0.35)! : cs.primary;
  static Color readingFieldFill(ColorScheme cs) =>
      cs.primary.withValues(alpha: cs.brightness == Brightness.dark ? 0.26 : 0.1);
  static Color readingFieldRule(ColorScheme cs) =>
      cs.primary.withValues(alpha: cs.brightness == Brightness.dark ? 0.7 : 0.45);

  /// Varaq soyalari ([strength] — 0..1, orqadagi varaqlar uchun yengilroq):
  /// keng yumshoq soya va varaq chetidagi ingichka soya.
  static List<BoxShadow> sheetShadow([double strength = 1]) => strength <= 0
      ? const []
      : [
          BoxShadow(
            color: ink.withValues(alpha: 0.10 * strength),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
          BoxShadow(
            color: ink.withValues(alpha: 0.08 * strength),
            blurRadius: 2,
            offset: const Offset(0, 1),
          ),
        ];
}
