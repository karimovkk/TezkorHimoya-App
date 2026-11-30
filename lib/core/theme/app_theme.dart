import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';
import 'app_text.dart';
import 'app_icons.dart';

/// Yorug' va qorong'i tema: logodagi ko'k (asosiy) va qora-kulrang (matn,
/// ikkilamchi) ranglar asosida. Barcha komponentlar uslubi shu yerda —
/// ekranlar faqat `Theme.of(context)` dan oladi.
abstract final class AppTheme {
  static ThemeData light() => _build(AppColors.light, AppColors.lightBackground);
  static ThemeData dark() => _build(AppColors.dark, AppColors.darkBackground);

  /// AI sahifasi ("tungi" ko'k, 2026-11-17): qorong'i tema, sirtlari brend
  /// ko'kiga moyil — zarralar halqasi va oq-ko'k nurlar foniga mos.
  static ThemeData aiNight() => _build(AppColors.aiNightScheme, AppColors.aiNightBackground);

  /// Burchaklar radiusi.
  static const radiusSm = 10.0;
  static const radiusMd = 14.0;
  static const radiusLg = 20.0;

  static ThemeData _build(ColorScheme s, Color background) {
    final isDark = s.brightness == Brightness.dark;
    final base = ThemeData(colorScheme: s, useMaterial3: true, brightness: s.brightness, fontFamily: AppText.body);
    final text = AppText.textTheme(base.textTheme, s.onSurface, s.onSurfaceVariant);
    final rounded = RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusMd));
    const buttonSize = Size(64, 52);
    final buttonText = text.labelLarge?.copyWith(fontSize: 16, fontWeight: FontWeight.w600);
    // Tugma foni: qorong'i temada ham brendning asl ko'ki — oq matn kontrasti
    // 5.9:1 (`#3B74FF` da 4.1:1 bo'lardi). Havola/ikonkalar `primary` da qoladi.
    final buttonColor = isDark ? AppColors.brandBlue : s.primary;

    OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(radiusMd),
      borderSide: BorderSide(color: c, width: w),
    );

    return base.copyWith(
      scaffoldBackgroundColor: background,
      canvasColor: background,
      textTheme: text,
      dividerColor: s.outlineVariant,
      splashFactory: InkSparkle.splashFactory,
      // Orqaga va yopish tugmalari ham ilova ikonkalari (Phosphor) bilan.
      actionIconTheme: ActionIconThemeData(
        backButtonIconBuilder: (_) => const Icon(AppIcons.back),
        closeButtonIconBuilder: (_) => const Icon(AppIcons.close),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        foregroundColor: s.onSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        shadowColor: s.shadow.withValues(alpha: 0.15),
        titleTextStyle: text.titleLarge?.copyWith(fontSize: 20),
        systemOverlayStyle: isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: buttonSize,
          shape: rounded,
          textStyle: buttonText,
          backgroundColor: buttonColor,
          foregroundColor: s.onPrimary,
          disabledBackgroundColor: s.onSurface.withValues(alpha: 0.12),
          disabledForegroundColor: s.onSurface.withValues(alpha: 0.38),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: buttonSize,
          shape: rounded,
          textStyle: buttonText,
          backgroundColor: buttonColor,
          foregroundColor: s.onPrimary,
          elevation: 0,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: buttonSize,
          shape: rounded,
          textStyle: buttonText,
          foregroundColor: s.onSurface,
          side: BorderSide(color: s.outline),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: s.primary,
          textStyle: text.labelLarge,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusSm)),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(style: IconButton.styleFrom(foregroundColor: s.onSurface)),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: buttonColor,
        foregroundColor: s.onPrimary,
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark ? s.surfaceContainerLow : s.surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: border(s.outline),
        enabledBorder: border(s.outline),
        focusedBorder: border(s.primary, 1.6),
        errorBorder: border(s.error),
        focusedErrorBorder: border(s.error, 1.6),
        disabledBorder: border(s.outlineVariant),
        labelStyle: TextStyle(color: s.onSurfaceVariant),
        floatingLabelStyle: WidgetStateTextStyle.resolveWith(
          (states) => TextStyle(
            color: states.contains(WidgetState.error)
                ? s.error
                : states.contains(WidgetState.focused)
                ? s.primary
                : s.onSurfaceVariant,
          ),
        ),
        hintStyle: TextStyle(color: s.onSurfaceVariant.withValues(alpha: 0.7)),
        prefixIconColor: s.onSurfaceVariant,
        suffixIconColor: s.onSurfaceVariant,
      ),
      cardTheme: CardThemeData(
        color: isDark ? s.surfaceContainerLow : s.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: s.outlineVariant),
        ),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: s.onSurfaceVariant,
        titleTextStyle: text.titleSmall?.copyWith(fontSize: 15),
        subtitleTextStyle: text.bodySmall,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: isDark ? s.surfaceContainerLow : s.surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: s.primaryContainer,
        elevation: 0,
        height: 68,
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(color: states.contains(WidgetState.selected) ? s.primary : s.onSurfaceVariant),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => text.labelSmall?.copyWith(
            fontSize: 12,
            fontWeight: states.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500,
            color: states.contains(WidgetState.selected) ? s.primary : s.onSurfaceVariant,
          ),
        ),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: s.primary,
        unselectedLabelColor: s.onSurfaceVariant,
        indicatorColor: s.primary,
        dividerColor: s.outlineVariant,
        labelStyle: text.titleSmall,
        unselectedLabelStyle: text.titleSmall?.copyWith(fontWeight: FontWeight.w500),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: s.surfaceContainer,
        selectedColor: s.primaryContainer,
        secondarySelectedColor: s.primaryContainer,
        labelStyle: text.labelLarge?.copyWith(color: s.onSurface),
        secondaryLabelStyle: text.labelLarge?.copyWith(color: s.onPrimaryContainer),
        side: BorderSide.none,
        shape: const StadiumBorder(),
        showCheckmark: false,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          selectedBackgroundColor: s.primaryContainer,
          selectedForegroundColor: s.onPrimaryContainer,
          foregroundColor: s.onSurface,
          side: BorderSide(color: s.outline),
          textStyle: text.labelLarge,
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: isDark ? s.surfaceContainerHigh : s.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusLg)),
        titleTextStyle: text.titleLarge,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: isDark ? s.surfaceContainerLow : s.surface,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: s.outline,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: s.inverseSurface,
        contentTextStyle: text.bodyMedium?.copyWith(color: s.onInverseSurface),
        actionTextColor: s.inversePrimary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      dividerTheme: DividerThemeData(color: s.outlineVariant, thickness: 1, space: 1),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: s.primary,
        linearTrackColor: s.primaryContainer,
        circularTrackColor: Colors.transparent,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? s.onPrimary : s.outline,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? s.primary : s.surfaceContainerHighest,
        ),
        trackOutlineColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? s.primary : s.outline,
        ),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? s.primary : Colors.transparent,
        ),
        checkColor: WidgetStatePropertyAll(s.onPrimary),
        side: BorderSide(color: s.outline, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? s.primary : s.outline,
        ),
      ),
      badgeTheme: BadgeThemeData(backgroundColor: s.error, textColor: s.onError),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(color: s.inverseSurface, borderRadius: BorderRadius.circular(8)),
        textStyle: text.bodySmall?.copyWith(color: s.onInverseSurface),
      ),
    );
  }
}
