import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/press_scale.dart';

/// Karta ichidagi och, ixcham amal (2026-11-20; kun tartibidagi "Natijani
/// topshirish ›", eslatmadagi "Qayta yuklash"): och ko'k fon, ko'k qalin
/// yozuv, ixtiyoriy belgi ([icon]) va "›" ([chevron]). Balandligi — 48 pt
/// (bosiladigan joy shuning o'zi).
///
/// Nomi "…" bilan kesilmaydi — sig'masa o'raladi. [expand] — to'liq enli
/// (aks holda o'z enida, chapda). [busy] — belgi o'rnida aylana, "›" yo'q,
/// bosilmaydi;
/// [onPressed] null — nofaol (kulrang).
class InlineAction extends StatelessWidget {
  const InlineAction({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.chevron = true,
    this.expand = false,
    this.busy = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool chevron;
  final bool expand;
  final bool busy;

  static const height = 48.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final enabled = onPressed != null && !busy;
    // Qorong'i temada ko'k matn ochroq (fonda kontrast ≥ 4.5:1).
    final blue = dark ? Color.lerp(cs.primary, cs.onPrimaryContainer, 0.35)! : cs.primary;
    final fg = enabled || busy ? blue : cs.onSurfaceVariant;
    final bg = !enabled && !busy
        ? cs.onSurface.withValues(alpha: 0.06)
        : (dark ? cs.primaryContainer.withValues(alpha: 0.5) : cs.primary.withValues(alpha: 0.09));
    final radius = BorderRadius.circular(12);
    // Band paytida "›" yo'q (amal allaqachon bajarilmoqda).
    final arrow = chevron && !busy;
    final lead = busy
        ? SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2, color: fg))
        : (icon == null ? null : Icon(icon, size: 18, color: fg));
    final content = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: height),
      child: Padding(
        padding: EdgeInsetsDirectional.fromSTEB(14, 10, arrow ? 10 : 14, 10),
        child: Row(
          mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
          children: [
            if (lead != null) ...[lead, const SizedBox(width: 8)],
            Flexible(
              child: Text(
                label,
                style: theme.textTheme.labelLarge?.copyWith(color: fg, fontWeight: FontWeight.w700),
              ),
            ),
            if (arrow) ...[const SizedBox(width: 4), Icon(AppIcons.chevronRight, size: 16, color: fg)],
          ],
        ),
      ),
    );
    final button = Semantics(
      button: true,
      enabled: enabled,
      child: Material(
        color: bg,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(onTap: enabled ? onPressed : null, child: content),
      ),
    );
    return Align(
      alignment: AlignmentDirectional.centerStart,
      widthFactor: expand ? null : 1,
      heightFactor: 1,
      child: enabled ? PressScale(child: button) : button,
    );
  }
}
