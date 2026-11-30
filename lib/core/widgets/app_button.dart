import 'package:material_ui/material_ui.dart';

enum AppButtonKind { primary, secondary, tonal, text, danger }

/// Ilova tugmasi. [loading] paytida bosilmaydi va aylana ko'rsatadi.
///
/// - `primary` — to'q ko'k (asosiy amal);
/// - `secondary` — chegarali;
/// - `tonal` — och fonli ikkinchi darajali amal (qorong'i temada ham
///   kontrast yetarli — [tonalStyle]);
/// - `text`, `danger`.
///
/// [wrapLabel] — nom "…" bilan kesilmaydi: sig'masa (tor ekran, katta matn)
/// bir necha qatorga o'raladi, tugma esa balandlashadi.
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.kind = AppButtonKind.primary,
    this.loading = false,
    this.icon,
    this.expand = true,
    this.wrapLabel = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final AppButtonKind kind;
  final bool loading;
  final IconData? icon;

  /// Kenglik bo'yicha to'liq.
  final bool expand;

  /// true — nom o'raladi (o'rtada, "…" yo'q), tugmaning ichki chetlari
  /// 24 × 12: ikki qatorli nom ham chetga yopishmaydi.
  final bool wrapLabel;

  /// [wrapLabel] dagi ichki chetlar.
  static const _wrapPadding = EdgeInsets.symmetric(horizontal: 24, vertical: 12);

  /// "Och" tugma uslubi (FilledButton uchun): yorug' temada `primary` ning
  /// och foni va ko'k matn, qorong'i temada `primaryContainer` va
  /// `onPrimaryContainer` (ko'k ustida ko'k matn kontrasti past bo'lardi).
  /// Tema hamma `FilledButton` ni to'q ko'k qiladi — shu sababli alohida.
  static ButtonStyle tonalStyle(BuildContext context, {Size? minimumSize, EdgeInsetsGeometry? padding}) {
    final s = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return FilledButton.styleFrom(
      backgroundColor: dark ? s.primaryContainer : s.primary.withValues(alpha: 0.1),
      foregroundColor: dark ? s.onPrimaryContainer : s.primary,
      minimumSize: minimumSize,
      padding: padding,
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final enabled = onPressed != null && !loading;
    final padding = wrapLabel ? _wrapPadding : null;
    final child = loading
        ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[Icon(icon, size: 18), const SizedBox(width: 8)],
              Flexible(
                child: wrapLabel
                    ? Text(label, textAlign: TextAlign.center)
                    : Text(label, overflow: TextOverflow.ellipsis),
              ),
            ],
          );
    final Widget button = switch (kind) {
      AppButtonKind.primary => FilledButton(
        style: padding == null ? null : FilledButton.styleFrom(padding: padding),
        onPressed: enabled ? onPressed : null,
        child: child,
      ),
      AppButtonKind.secondary => OutlinedButton(
        style: padding == null ? null : OutlinedButton.styleFrom(padding: padding),
        onPressed: enabled ? onPressed : null,
        child: child,
      ),
      AppButtonKind.tonal => FilledButton(
        style: tonalStyle(context, padding: padding),
        onPressed: enabled ? onPressed : null,
        child: child,
      ),
      AppButtonKind.text => TextButton(
        style: padding == null ? null : TextButton.styleFrom(padding: padding),
        onPressed: enabled ? onPressed : null,
        child: child,
      ),
      AppButtonKind.danger => FilledButton(
        style: FilledButton.styleFrom(backgroundColor: scheme.error, foregroundColor: scheme.onError, padding: padding),
        onPressed: enabled ? onPressed : null,
        child: child,
      ),
    };
    return expand ? SizedBox(width: double.infinity, child: button) : button;
  }
}
