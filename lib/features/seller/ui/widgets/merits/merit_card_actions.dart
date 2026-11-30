import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/press_scale.dart';

/// Karta amali: nom, belgi, ko'rinish ([tonal] — och ko'k fonli asosiy;
/// aks holda fonsiz matn), [danger] — qizil (qaytarib bo'lmaydigan amal).
class MeritCardAction {
  const MeritCardAction({
    required this.label,
    required this.icon,
    required this.onPressed,
    this.tonal = false,
    this.danger = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final bool tonal;
  final bool danger;
}

/// Karta pastidagi bitta yoki ikkita amal (2026-11-24: "yetim element yo'q"):
/// ikkalasi yonma-yon sig'sa — teng ikki ustun, sig'masa (tor ekran, katta
/// matn) — ustma-ust, har biri to'liq enli. `Wrap` yo'q: ikkinchi qatorga
/// yolg'iz tugma tushmaydi. Nom "…" bilan kesilmaydi, so'z bo'linmaydi;
/// bosiladigan joy ≥ 48 pt.
class MeritCardActions extends StatelessWidget {
  const MeritCardActions({super.key, required this.primary, this.secondary});

  final MeritCardAction primary;
  final MeritCardAction? secondary;

  static const _gap = 8.0;
  static const _iconSize = 18.0;
  static const _pad = 14.0;

  static TextStyle _style(ThemeData theme) => theme.textTheme.labelLarge!.copyWith(fontWeight: FontWeight.w700);

  /// Amalning bir qatordagi eni (belgi, oraliq va ichki joy bilan).
  static double _width(BuildContext context, MeritCardAction a) {
    final painter = TextPainter(
      text: TextSpan(text: a.label, style: _style(Theme.of(context))),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final w = painter.width;
    painter.dispose();
    return w + _iconSize + 8 + _pad * 2 + 2;
  }

  @override
  Widget build(BuildContext context) {
    final second = secondary;
    if (second == null) return _ActionButton(action: primary);
    return LayoutBuilder(
      builder: (context, c) {
        final half = (c.maxWidth - _gap) / 2;
        final side = _width(context, primary) <= half && _width(context, second) <= half;
        if (side) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _ActionButton(action: second)),
              const SizedBox(width: _gap),
              Expanded(child: _ActionButton(action: primary)),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _ActionButton(action: primary),
            const SizedBox(height: _gap),
            _ActionButton(action: second),
          ],
        );
      },
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({required this.action});

  final MeritCardAction action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final enabled = action.onPressed != null;
    final blue = dark ? Color.lerp(cs.primary, cs.onPrimaryContainer, 0.35)! : cs.primary;
    final fg = !enabled
        ? cs.onSurfaceVariant
        : action.danger
        ? cs.error
        : blue;
    final bg = !action.tonal
        ? Colors.transparent
        : !enabled
        ? cs.onSurface.withValues(alpha: 0.06)
        : (dark ? cs.primaryContainer.withValues(alpha: 0.5) : cs.primary.withValues(alpha: 0.09));
    final radius = BorderRadius.circular(12);
    final button = Semantics(
      button: true,
      enabled: enabled,
      child: Material(
        color: bg,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: action.onPressed,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: MeritCardActions._pad, vertical: 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(action.icon, size: MeritCardActions._iconSize, color: fg),
                  const SizedBox(width: 8),
                  Flexible(
                    child: FitText(
                      action.label,
                      textAlign: TextAlign.center,
                      style: MeritCardActions._style(theme).copyWith(color: fg),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    return enabled ? PressScale(child: button) : button;
  }
}
