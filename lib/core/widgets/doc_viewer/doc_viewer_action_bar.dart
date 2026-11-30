import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_viewer_args.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';

/// Ko'ruvchining pastki paneli: asosiy amal — to'liq enli ko'k tugma
/// ([WideButton], nomi kesilmaydi), qolganlari uning chapida kvadrat
/// chegarali tugmalar (nomi — ko'rsatma va ekran o'quvchi yozuvi). Asosiy
/// amal bo'lmasa — chegarali keng tugmalar (sig'masa ostma-ost). Nom so'z
/// o'rtasidan bo'linmaydi: eng uzun so'z sig'adigan darajadan katta matn
/// kichraytiriladi (kamida tizimdagi oddiy o'lcham); u ham sig'masa kvadrat
/// tugmalar alohida qatorga o'tadi. Tizim matni ×1,6 dan oshmaydi. Pastki
/// xavfsiz hudud hisobga olinadi.
class DocViewerActionBar extends StatelessWidget {
  const DocViewerActionBar({super.key, required this.actions});

  final List<DocViewerAction> actions;

  static const square = 52.0;
  static const _gap = 10.0;

  /// [WideButton] ichki chetlari (20 + 20) va yaxlitlash zaxirasi.
  static const _buttonPad = 42.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: dark ? cs.surfaceContainerLow : cs.surface,
        border: Border(top: BorderSide(color: cs.outlineVariant)),
      ),
      child: SafeArea(
        top: false,
        // Hujjat uchun joy qolsin: panel matni ×1,6 dan oshmaydi (hujjatning
        // o'zi "O'qish" rejimida to'liq kattalashadi).
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.6,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: LayoutBuilder(builder: (context, c) => _content(context, c.maxWidth)),
          ),
        ),
      ),
    );
  }

  Widget _content(BuildContext context, double width) {
    final theme = Theme.of(context);
    final primary = [
      for (final a in actions)
        if (a.primary) a,
    ];
    final others = [
      for (final a in actions)
        if (!a.primary) a,
    ];
    VoidCallback? tap(DocViewerAction a) => a.onPressed == null ? null : () => a.onPressed!(context);
    Widget wide(DocViewerAction a, {bool secondary = false}) => WideButton(
      label: a.label,
      icon: a.icon,
      kind: secondary ? WideButtonKind.secondary : WideButtonKind.primary,
      onPressed: tap(a),
    );
    List<Widget> spaced(List<Widget> items, Widget gap) => [
      for (var i = 0; i < items.length; i++) ...[if (i > 0) gap, items[i]],
    ];

    // Tugma yozuvining eng uzun so'zi (oddiy o'lchamda) va joriy matn kattaligi.
    final style =
        theme.filledButtonTheme.style?.textStyle?.resolve(const <WidgetState>{}) ??
        theme.textTheme.labelLarge ??
        const TextStyle();
    final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
    double word(String label) {
      final p = TextPainter(
        text: TextSpan(text: label, style: style),
        textDirection: Directionality.of(context),
        textScaler: TextScaler.noScaling,
      )..layout();
      final w = p.minIntrinsicWidth;
      p.dispose();
      return w;
    }

    /// [list] yozuvlari [room] ga so'z bo'linmay sig'adigan eng katta matn kattaligi.
    double fit(Iterable<DocViewerAction> list, double room) => list.fold(double.infinity, (k, a) {
      final w = word(a.label);
      return w <= 0 ? k : math.min(k, room / w);
    });
    Widget clamp(double k, Widget child) =>
        k >= scale ? child : MediaQuery.withClampedTextScaling(maxScaleFactor: math.max(1.0, k), child: child);

    if (primary.isEmpty) {
      final half = (width - _gap) / 2 - _buttonPad;
      final inRow = others.length == 1 || (others.length == 2 && fit(others, half) >= math.min(scale, 1.3));
      final buttons = [for (final a in others) wide(a, secondary: true)];
      if (inRow) {
        final k = fit(others, others.length == 2 ? half : width - _buttonPad);
        return clamp(
          k,
          Row(
            children: spaced([for (final b in buttons) Expanded(child: b)], const SizedBox(width: _gap)),
          ),
        );
      }
      return clamp(
        fit(others, width - _buttonPad),
        Column(
          mainAxisSize: MainAxisSize.min,
          children: spaced(buttons, const SizedBox(height: _gap)),
        ),
      );
    }

    Widget main(double room) => clamp(
      fit(primary, room),
      primary.length == 1
          ? wide(primary.first)
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: spaced([for (final a in primary) wide(a)], const SizedBox(height: _gap)),
            ),
    );
    if (others.isEmpty) return main(width - _buttonPad);
    final squares = [for (final a in others) _SquareButton(action: a, onPressed: tap(a))];
    final beside = width - others.length * (square + _gap) - _buttonPad;
    if (fit(primary, beside) >= 1) {
      return Row(
        children: [
          for (final s in squares) ...[s, const SizedBox(width: _gap)],
          Expanded(child: main(beside)),
        ],
      );
    }
    // Juda tor: kvadrat tugmalar alohida qatorda, asosiy tugma to'liq enda.
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(children: spaced(squares, const SizedBox(width: _gap))),
        const SizedBox(height: _gap),
        main(width - _buttonPad),
      ],
    );
  }
}

class _SquareButton extends StatelessWidget {
  const _SquareButton({required this.action, required this.onPressed});

  final DocViewerAction action;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Tooltip(
      message: action.label,
      excludeFromSemantics: true,
      child: SizedBox.square(
        dimension: DocViewerActionBar.square,
        child: OutlinedButton(
          style: OutlinedButton.styleFrom(
            padding: EdgeInsets.zero,
            minimumSize: const Size.square(DocViewerActionBar.square),
          ),
          onPressed: onPressed,
          // Nomi tugmaning ekran o'quvchi yozuvi bo'ladi.
          child: Icon(
            action.icon,
            size: 22,
            semanticLabel: action.label,
            color: onPressed == null ? cs.onSurfaceVariant : cs.primary,
          ),
        ),
      ),
    );
  }
}
