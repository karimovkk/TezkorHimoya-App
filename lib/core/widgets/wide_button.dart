import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/widgets/app_button.dart';

/// To'liq enli tugma turi.
enum WideButtonKind {
  /// Brend ko'ki — "navbat sizda" (to'lash, tanlash, chat).
  primary,

  /// Chegarali — ikkinchi darajali amal.
  secondary,

  /// Och ko'k — yordamchi amal (holatni yangilash, faqat o'qish chati).
  tonal,

  /// Qizil — qaytarib bo'lmaydigan amalni tasdiqlash (bekor qilish).
  danger,

  /// Qizil chegarali — xavfli amalni boshlash (oyna ochiladi).
  dangerOutline,
}

/// To'liq enli tugma (xizmat sahifasi, 2026-11-19; 2026-11-20 dan Buyurtmalarda
/// ham). Nomi hech qachon "…" bilan kesilmaydi ([AppButton] esa kesadi):
/// belgi bilan bir qatorga sig'sa — belgi va nom; sig'masa — belgisiz; u ham
/// sig'masa (tor ekran, katta matn) nom o'rtada bir necha qatorga o'raladi va
/// tugma balandlashadi.
///
/// O'lcham va burchak — temadan (52 pt, 14); [height] — kichikroq joylar
/// uchun (kamida 44 pt; bosiladigan joy baribir ≥ 48 pt). [busy] — belgi
/// o'rnida aylana (amal bajarilmoqda).
class WideButton extends StatelessWidget {
  const WideButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.secondary = false,
    this.kind,
    this.height,
    this.busy = false,
  });

  final String label;

  /// null — nofaol.
  final VoidCallback? onPressed;
  final IconData? icon;

  /// Eski nom (xizmat sahifasi): chegarali tugma. [kind] berilsa — u ustun.
  final bool secondary;
  final WideButtonKind? kind;
  final double? height;
  final bool busy;

  static const _iconSize = 20.0;
  static const _gap = 8.0;
  static const _padding = EdgeInsets.symmetric(horizontal: 20, vertical: 12);

  WideButtonKind get _kind => kind ?? (secondary ? WideButtonKind.secondary : WideButtonKind.primary);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final k = _kind;
    final outlined = k == WideButtonKind.secondary || k == WideButtonKind.dangerOutline;
    final themed = outlined ? theme.outlinedButtonTheme.style : theme.filledButtonTheme.style;
    final style = themed?.textStyle?.resolve(const <WidgetState>{}) ?? theme.textTheme.labelLarge;
    final minimum = height == null ? null : Size(0, height!);
    return LayoutBuilder(
      builder: (context, c) {
        var withIcon = icon != null || busy;
        if (withIcon) {
          final painter = TextPainter(
            text: TextSpan(text: label, style: style),
            textDirection: Directionality.of(context),
            textScaler: MediaQuery.textScalerOf(context),
            maxLines: 1,
          )..layout();
          withIcon = painter.width + _iconSize + _gap <= c.maxWidth - _padding.horizontal;
          painter.dispose();
        }
        final text = Text(label, textAlign: TextAlign.center);
        final Widget lead = busy
            ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2.2))
            : Icon(icon, size: _iconSize);
        final child = withIcon
            ? Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  lead,
                  const SizedBox(width: _gap),
                  Flexible(child: text),
                ],
              )
            : text;
        final Widget button = switch (k) {
          WideButtonKind.primary => FilledButton(
            style: FilledButton.styleFrom(padding: _padding, minimumSize: minimum),
            onPressed: onPressed,
            child: child,
          ),
          WideButtonKind.tonal => FilledButton(
            style: AppButton.tonalStyle(context, padding: _padding, minimumSize: minimum ?? const Size(64, 52)),
            onPressed: onPressed,
            child: child,
          ),
          WideButtonKind.danger => FilledButton(
            style: FilledButton.styleFrom(
              padding: _padding,
              minimumSize: minimum,
              backgroundColor: cs.error,
              foregroundColor: cs.onError,
            ),
            onPressed: onPressed,
            child: child,
          ),
          WideButtonKind.secondary => OutlinedButton(
            style: OutlinedButton.styleFrom(padding: _padding, minimumSize: minimum),
            onPressed: onPressed,
            child: child,
          ),
          WideButtonKind.dangerOutline => OutlinedButton(
            style: OutlinedButton.styleFrom(
              padding: _padding,
              minimumSize: minimum,
              foregroundColor: cs.error,
              side: BorderSide(color: cs.error.withValues(alpha: 0.5)),
            ),
            onPressed: onPressed,
            child: child,
          ),
        };
        return SizedBox(width: double.infinity, child: button);
      },
    );
  }
}
