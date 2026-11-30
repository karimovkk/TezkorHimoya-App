import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/logic/answer_blocks.dart';

/// TH AI javobi matni: sarlavhalar, xatboshilar, belgili va raqamli
/// ro'yxatlar, **qalin** bo'laklar ([parseAnswerBlocks]). Matn ilova yozuvida
/// ([serverText] — kirill, yangi lotin). Hech qayerda "…" bilan kesilmaydi.
class LawyerAiText extends StatelessWidget {
  const LawyerAiText(this.text, {super.key});

  final String text;

  /// Eng uzun so'z sig'masa shrift shuncha marta kichrayishi mumkin (tor
  /// ekran va katta matn — so'z o'rtasidan bo'linmasin).
  static const minScale = 0.6;

  /// Ro'yxat bandlarining chap joyi.
  static const _indent = 30.0;

  @override
  Widget build(BuildContext context) {
    final blocks = parseAnswerBlocks(text);
    final column = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < blocks.length; i++)
          Padding(
            padding: EdgeInsets.only(top: i == 0 ? 0 : 10),
            child: _block(context, blocks[i]),
          ),
      ],
    );
    return LayoutBuilder(
      builder: (context, box) {
        final k = _fit(context, box.maxWidth - _indent);
        if (k >= 1) return column;
        final factor = MediaQuery.textScalerOf(context).scale(15) / 15;
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(factor * k)),
          child: column,
        );
      },
    );
  }

  /// Eng uzun so'z [width] ga sig'ishi uchun koeffitsient (1 — kichraymaydi).
  double _fit(BuildContext context, double width) {
    if (!width.isFinite || width <= 0) return 1;
    final words = serverText(context, text).split(RegExp(r'\s+')).where((w) => w.length > 8).toList()
      ..sort((a, b) => b.length - a.length);
    if (words.isEmpty) return 1;
    final style = Theme.of(context).textTheme.titleSmall?.copyWith(fontSize: 15.5, fontWeight: FontWeight.w700);
    final painter = TextPainter(
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    );
    var widest = 0.0;
    for (final w in words.take(6)) {
      painter
        ..text = TextSpan(text: w.replaceAll('*', '').replaceAll('_', ''), style: style)
        ..layout();
      if (painter.width > widest) widest = painter.width;
    }
    painter.dispose();
    if (widest <= width) return 1;
    return (width / widest).clamp(minScale, 1.0);
  }

  Widget _block(BuildContext context, AnswerBlock b) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final body = theme.textTheme.bodyMedium?.copyWith(fontSize: 15, height: 1.5, color: cs.onSurface);
    return switch (b) {
      AnswerHeading(:final text) => Padding(
        padding: const EdgeInsets.only(top: 2),
        child: _Inline(text, style: theme.textTheme.titleSmall?.copyWith(fontSize: 15.5, height: 1.35)),
      ),
      AnswerParagraph(:final lines) => _Inline(lines.join('\n'), style: body),
      AnswerBullets(:final items) => _List(items: items, style: body),
      AnswerNumbers(:final items, :final start) => _List(items: items, style: body, start: start),
    };
  }
}

/// Bir qator matn: qalin bo'laklar bilan.
class _Inline extends StatelessWidget {
  const _Inline(this.text, {required this.style});

  final String text;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final spans = answerSpans(text);
    return Text.rich(
      TextSpan(
        style: style,
        children: [
          for (final s in spans)
            TextSpan(
              text: serverText(context, s.text),
              style: s.bold ? const TextStyle(fontWeight: FontWeight.w700) : null,
            ),
        ],
      ),
    );
  }
}

/// Ro'yxat: [start] berilsa — raqamli (och ko'k doirada raqam), aks holda
/// ko'k nuqtali.
class _List extends StatelessWidget {
  const _List({required this.items, required this.style, this.start});

  final List<String> items;
  final TextStyle? style;
  final int? start;

  @override
  Widget build(BuildContext context) {
    final n = start;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var j = 0; j < items.length; j++)
          Padding(
            padding: EdgeInsets.only(top: j == 0 ? 0 : 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 30,
                  child: Align(
                    alignment: AlignmentDirectional.topStart,
                    child: n == null ? const _Bullet() : _Number(n + j),
                  ),
                ),
                Expanded(child: _Inline(items[j], style: style)),
              ],
            ),
          ),
      ],
    );
  }
}

/// Raqamli ro'yxat belgisi: och ko'k doira ichida raqam (kamida 22 × 22).
class _Number extends StatelessWidget {
  const _Number(this.n);

  final int n;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.only(top: 1),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: dark ? cs.primaryContainer : cs.primary.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(11),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 22, minHeight: 22),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 5),
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: Text(
                '$n',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: dark ? cs.onPrimaryContainer : cs.primary,
                  fontWeight: FontWeight.w700,
                  height: 1,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Belgili ro'yxat nuqtasi — birinchi qator o'rtasiga tekislangan (15 pt,
/// qator 1,5; katta matnda ham).
class _Bullet extends StatelessWidget {
  const _Bullet();

  @override
  Widget build(BuildContext context) {
    final line = MediaQuery.textScalerOf(context).scale(15) * 1.5;
    return Container(
      margin: EdgeInsetsDirectional.only(top: line / 2 - 3, start: 8),
      width: 6,
      height: 6,
      decoration: BoxDecoration(color: Theme.of(context).colorScheme.primary, shape: BoxShape.circle),
    );
  }
}
