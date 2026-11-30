import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';

/// Ikki to'liq enli tugma: ikkala nom yarim enga bir qatorda sig'sa —
/// yonma-yon (belgi sig'masa — belgisiz, [WideButton] o'zi hal qiladi), aks
/// holda (tor ekran, katta matn) ustma-ust. Nomlar hech qachon "…" bilan
/// kesilmaydi va so'z o'rtasidan bo'linmaydi.
class WsButtonPair extends StatelessWidget {
  const WsButtonPair({super.key, required this.first, required this.second});

  /// Chapdagi (ustma-ust bo'lsa — pastdagi) ikkinchi darajali tugma.
  final WideButton first;

  /// O'ngdagi (ustma-ust bo'lsa — tepadagi) asosiy tugma.
  final WideButton second;

  static const _gap = 8.0;

  /// Tugma ichidagi gorizontal joy (WideButton: 20 + 20).
  static const _chrome = 40.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style =
        theme.filledButtonTheme.style?.textStyle?.resolve(const <WidgetState>{}) ?? theme.textTheme.labelLarge;
    return LayoutBuilder(
      builder: (context, c) {
        final half = (c.maxWidth - _gap) / 2;
        bool fits(String label) {
          final p = TextPainter(
            text: TextSpan(text: label, style: style),
            textDirection: Directionality.of(context),
            textScaler: MediaQuery.textScalerOf(context),
            maxLines: 1,
          )..layout();
          final ok = p.width + _chrome <= half;
          p.dispose();
          return ok;
        }

        if (fits(first.label) && fits(second.label)) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: first),
              const SizedBox(width: _gap),
              Expanded(child: second),
            ],
          );
        }
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            second,
            const SizedBox(height: _gap),
            first,
          ],
        );
      },
    );
  }
}
