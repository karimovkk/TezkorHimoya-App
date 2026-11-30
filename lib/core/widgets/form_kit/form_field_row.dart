import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/motion_size.dart';
import 'package:tezkor_himoya_app/core/widgets/tinted_glyph.dart';

/// Forma qatori (tanlanadigan qiymat: sana, vaqt, tur, eslatma): chapda fonsiz
/// glif (24 pt, `primary`), o'rtada tepada kichik kulrang yorliq ([label]),
/// ostida qiymat ([value], to'q) yoki bo'sh bo'lsa [placeholder] (kulrang);
/// o'ngda "›" ([chevron]) yoki [trailing]. Butun qator bosiladi ([onTap],
/// balandligi ≥ 56 pt). [error] — qiymat ostida qizil matn (silliq chiqadi).
/// Hech narsa "…" bilan kesilmaydi — uzun qiymat keyingi qatorga o'tadi.
///
/// [FormSection] ichida ishlatiladi:
///
/// ```dart
/// FormFieldRow(
///   icon: AppIcons.calendar,
///   label: l.calendarDate,
///   value: formatDay(date),
///   onTap: () => showDateSheet(...),
/// )
/// ```
class FormFieldRow extends StatelessWidget {
  const FormFieldRow({
    super.key,
    required this.label,
    this.value,
    this.placeholder,
    this.icon,
    this.image,
    this.trailing,
    this.chevron = true,
    this.onTap,
    this.error,
    this.enabled = true,
    this.note,
  });

  final String label;

  /// Tanlangan qiymat; null yoki bo'sh — [placeholder].
  final String? value;
  final String? placeholder;
  final IconData? icon;

  /// Glif rasmi (`assets/images/glyphs/*.png`) — [icon] o'rniga.
  final String? image;

  /// "›" o'rniga (kalit, son, belgi).
  final Widget? trailing;
  final bool chevron;
  final VoidCallback? onTap;
  final String? error;
  final bool enabled;

  /// Qiymat ostida kulrang izoh (masalan, "Viloyatni ro'yxatdan qayta tanlang"); xato emas.
  final String? note;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final shown = value;
    final empty = shown == null || shown.isEmpty;
    final tap = enabled ? onTap : null;
    final muted = cs.onSurfaceVariant;
    final glyph = icon != null || image != null;
    final problem = error;
    final end = trailing ?? (chevron && tap != null ? Icon(AppIcons.chevronRight, size: 18, color: muted) : null);
    final content = Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 11, 12, 11),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Glif yorliq va qiymat o'rtasida (xato matni ostida — glifni surmaydi).
          Row(
            children: [
              if (glyph) ...[
                TintedGlyph(icon: icon, image: image, size: 24, color: enabled ? null : muted.withValues(alpha: 0.6)),
                const SizedBox(width: FormRowLabel.glyphGap),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    FormRowLabel(label, error: problem != null && problem.isNotEmpty),
                    const SizedBox(height: 2),
                    // Uzun so'z (320 pt, katta matn) bo'linmaydi — shrift kichrayadi.
                    FitText(
                      empty ? (placeholder ?? '') : shown,
                      style: FormRowLabel.valueStyle(theme, empty: empty, enabled: enabled) ?? const TextStyle(),
                    ),
                    if (note case final n? when n.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(n, style: theme.textTheme.bodySmall?.copyWith(color: muted)),
                    ],
                  ],
                ),
              ),
              if (end != null) ...[const SizedBox(width: 8), end],
            ],
          ),
          Padding(
            padding: EdgeInsetsDirectional.only(start: glyph ? FormRowLabel.textIndent : 0),
            child: FormRowError(problem),
          ),
        ],
      ),
    );
    return Semantics(
      button: tap != null,
      enabled: enabled,
      label: [
        label,
        if (!empty) shown,
        if (note case final n? when n.isNotEmpty) n,
        if (problem != null && problem.isNotEmpty) problem,
      ].join(', '),
      excludeSemantics: true,
      onTap: tap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(onTap: tap, child: content),
        ),
      ),
    );
  }
}

/// Qator yorlig'i: kichik kulrang yozuv (xatoda — qizil, fokusda — ko'k).
class FormRowLabel extends StatelessWidget {
  const FormRowLabel(this.text, {super.key, this.error = false, this.focused = false});

  final String text;
  final bool error;
  final bool focused;

  /// Glif (24) va matn orasidagi joy.
  static const glyphGap = 14.0;

  /// Matn chizig'i glifdan keyin: glif + oraliq.
  static const textIndent = 24 + glyphGap;

  /// Qiymat uslubi: 16 pt, to'q (bo'sh — kulrang yo'riqnoma).
  static TextStyle? valueStyle(ThemeData theme, {bool empty = false, bool enabled = true}) {
    final cs = theme.colorScheme;
    final color = !enabled
        ? cs.onSurface.withValues(alpha: 0.38)
        : empty
        ? cs.onSurfaceVariant.withValues(alpha: 0.75)
        : cs.onSurface;
    return theme.textTheme.bodyLarge?.copyWith(
      fontSize: 16,
      height: 1.3,
      fontWeight: empty ? FontWeight.w400 : FontWeight.w500,
      color: color,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final color = error
        ? cs.error
        : focused
        ? cs.primary
        : cs.onSurfaceVariant;
    return AnimatedDefaultTextStyle(
      duration: motionDurationOf(context, const Duration(milliseconds: 160)),
      style: (theme.textTheme.bodySmall ?? const TextStyle(fontSize: 12)).copyWith(
        fontSize: 12.5,
        fontWeight: FontWeight.w500,
        color: color,
        height: 1.3,
      ),
      child: FitText(text, style: const TextStyle()),
    );
  }
}

/// Qator ostidagi xato matni (qizil): chiqishi va yo'qolishi silliq.
class FormRowError extends StatelessWidget {
  const FormRowError(this.text, {super.key});

  final String? text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final message = text;
    return MotionSize(
      duration: const Duration(milliseconds: 180),
      child: message == null || message.isEmpty
          ? const SizedBox(width: double.infinity)
          : Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                message,
                style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error, height: 1.35),
              ),
            ),
    );
  }
}
