import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_tile.dart';

/// Holat qatorining ohangi (rang qoidasi, 2026-11-20): [info] — och ko'k
/// (jarayonda, kutilmoqda, ma'lumot); [neutral] — kulrang (yopilgan, nofaol);
/// [danger] — qizil (faqat xato, muvaffaqiyatsiz, muddati o'tgan). Holat
/// rang bilan emas, belgi bilan farqlanadi (qum soat, hamyon, soat…).
enum StateBarTone { info, neutral, danger }

/// Karta ichidagi holat qatori (ish kartasi, 2026-11-20): chapda fonsiz bir
/// rangli belgi, nomi va ostida qisqa izoh, o'ngda vaqt ([time] — masalan,
/// "24:12" yoki "2 kun"; raqamlar sakramaydi). Vaqt yonida matn tor ustunga
/// siqilib qolsa (tor ekran, katta matn) — vaqt matn ostiga tushadi: qaysi
/// joylashuvda qatorlar kamroq bo'lsa, o'sha (teng bo'lsa — vaqt o'ngda).
/// [title] bo'sh bo'lsa — faqat izoh (oddiy matn). Hech narsa "…" bilan
/// kesilmaydi, so'z bo'linmaydi. Ekran o'quvchi bir butun qilib o'qiydi.
class StateBar extends StatelessWidget {
  const StateBar({
    super.key,
    required this.icon,
    required this.title,
    this.text = '',
    this.time = '',
    this.tone = StateBarTone.info,
  });

  final IconData icon;
  final String title;
  final String text;
  final String time;
  final StateBarTone tone;

  static const _glyph = 34.0;
  static const _gap = 8.0;

  /// Joylashuv qarorlari (vaqt o'ngda yoki matn ostida) — matnlar, en va
  /// shriftlar bo'yicha (2026-11-21, issiqlik tekshiruvi): sanoq har soniyada
  /// yangilanganda raqamlar teng enli, qaror o'zgarmaydi — matnlar har
  /// soniyada qayta o'lchanmaydi (avval har tikda 7 ta o'lchov edi).
  static final _belowCache = <Object, bool>{};
  static final _digit = RegExp(r'\d');

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    // Qorong'i temada ko'k matn ochroq (fonda kontrast ≥ 4.5:1).
    final blue = dark ? Color.lerp(cs.primary, cs.onPrimaryContainer, 0.35)! : cs.primary;
    final (bg, glyph, accent) = switch (tone) {
      StateBarTone.info => (dark ? cs.surfaceContainerHigh : cs.primary.withValues(alpha: 0.06), null, blue),
      StateBarTone.neutral => (
        dark ? cs.surfaceContainerHigh : cs.surfaceContainer,
        cs.onSurfaceVariant,
        cs.onSurfaceVariant,
      ),
      StateBarTone.danger => (cs.errorContainer, cs.error, dark ? cs.onErrorContainer : cs.error),
    };
    final titleColor = tone == StateBarTone.danger ? (dark ? cs.onErrorContainer : cs.onSurface) : cs.onSurface;
    final titleStyle = theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600, color: titleColor);
    // Sarlavhasiz qator — oddiy izoh (o'qilishi oson, kattaroq).
    final textStyle = (title.isEmpty ? theme.textTheme.bodyMedium : theme.textTheme.bodySmall)?.copyWith(
      color: title.isEmpty
          ? titleColor
          : (tone == StateBarTone.danger && dark ? cs.onErrorContainer : cs.onSurfaceVariant),
      height: title.isEmpty ? 1.35 : null,
    );
    final timeStyle = theme.textTheme.titleMedium?.copyWith(
      color: accent,
      fontWeight: FontWeight.w700,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    return MergeSemantics(
      child: Container(
        padding: const EdgeInsetsDirectional.fromSTEB(10, 10, 14, 10),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(14)),
        child: LayoutBuilder(
          builder: (context, c) {
            // Vaqt o'ngda. Matnning eng uzun so'zi uning yonida sig'masa yoki matn
            // vaqt yonida ko'proq qatorga cho'zilsa (masalan, 5 qator o'rniga 3 + vaqt) —
            // vaqt matn ostiga tushadi (so'z bo'linmaydi).
            var below = false;
            final scaler = MediaQuery.textScalerOf(context);
            final direction = Directionality.of(context);
            final key = (
              title,
              text,
              time.replaceAll(_digit, '0'),
              c.maxWidth,
              scaler,
              direction,
              titleStyle,
              textStyle,
              timeStyle,
            );
            final known = time.isEmpty ? false : _belowCache[key];
            if (known != null) {
              below = known;
            } else {
              TextPainter paint(String s, TextStyle? st, [double width = double.infinity]) => TextPainter(
                text: TextSpan(text: s, style: st),
                textDirection: direction,
                textScaler: scaler,
              )..layout(maxWidth: width);
              double measure(String s, TextStyle? st, {bool word = false}) {
                if (s.isEmpty) return 0;
                final p = paint(s, st);
                final w = word ? p.minIntrinsicWidth : p.width;
                p.dispose();
                return w;
              }

              int lines(String s, TextStyle? st, double width) {
                if (s.isEmpty) return 0;
                final p = paint(s, st, width);
                final n = p.computeLineMetrics().length;
                p.dispose();
                return n;
              }

              final full = c.maxWidth - _glyph - _gap;
              final room = full - 10 - measure(time, timeStyle);
              below = math.max(measure(title, titleStyle, word: true), measure(text, textStyle, word: true)) > room;
              if (!below) {
                final beside = lines(title, titleStyle, room) + lines(text, textStyle, room);
                final under = lines(title, titleStyle, full) + lines(text, textStyle, full) + 1;
                below = beside > under;
              }
              if (_belowCache.length >= 64) _belowCache.clear();
              _belowCache[key] = below;
            }
            final timeText = Text(time, style: timeStyle);
            return Row(
              children: [
                IconTile(icon: icon, size: _glyph, color: glyph),
                const SizedBox(width: _gap),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Eng uzun so'z ham sig'adi (juda tor joyda shrift biroz kichrayadi).
                      if (title.isNotEmpty) FitText(title, style: titleStyle!, minScale: 0.7),
                      if (text.isNotEmpty) ...[
                        if (title.isNotEmpty) const SizedBox(height: 1),
                        FitText(text, style: textStyle!, minScale: 0.7),
                      ],
                      if (below) ...[const SizedBox(height: 4), timeText],
                    ],
                  ),
                ),
                if (time.isNotEmpty && !below) ...[const SizedBox(width: 10), timeText],
              ],
            );
          },
        ),
      ),
    );
  }
}
