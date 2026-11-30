import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_badge.dart';

/// "Advokat qidirilmoqda" — ish kartasidagi holat qatori (2026-11-21, v3):
/// so'rov sahifasida ham, Tezkor advokat bosh sahifasidagi faol so'rovda va
/// "Mening so'rovlarim"da ham BITTA vidjet (`UrgentStatusHead` chizadi —
/// vaqt va kutish boshi bir joyda hisoblanadi).
///
/// `StateBar` (och ko'k) bilan aynan bir xil qator — faqat chapda egasi
/// tasdiqlagan qidirayotgan jonli lupa ([IconBadge] `duoSearch`, 2026-11-19:
/// belgi joyning 70 % i — boshqa qatorlardagi 34 pt glif o'lchamida; harakat
/// uchun shaffof cheti qator hoshiyasiga chiqadi, joylashuvga ta'sir
/// qilmaydi). O'ngda kutish vaqti ([time], ko'k): nom yoki izohning eng uzun
/// so'zi uning yonida sig'masa yoki matn vaqt yonida ko'proq qatorga
/// cho'zilsa — vaqt matn ostiga tushadi. Hech narsa "…" bilan kesilmaydi, so'z
/// bo'linmaydi. Ekran o'quvchi bir butun qilib o'qiydi ("Advokat
/// qidirilmoqda, Kutish vaqti 03:06").
class UrgentSearchingBar extends StatelessWidget {
  const UrgentSearchingBar({super.key, this.title, this.text = '', this.time = ''});

  /// Nom; null — "Advokat qidirilmoqda".
  final String? title;

  /// Ixtiyoriy izoh (nom ostida; ro'yxat kartasida — yo'q).
  final String text;

  /// Kutish vaqti ('' — ko'rsatilmaydi).
  final String time;

  /// `StateBar` dagi glif joyi va oralig'i.
  static const glyph = 34.0;
  static const _gap = 8.0;
  static const _timeGap = 10.0;

  /// Jonli lupa: belgi [IconBadge.glyphFraction] ulushida ≈ [glyph].
  static const badge = 48.0;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final title = this.title ?? l.urgentHeadOpenPool;
    // StateBar (info) ranglari: qorong'i temada ko'k vaqt ochroq (kontrast ≥ 4.5:1).
    final blue = dark ? Color.lerp(cs.primary, cs.onPrimaryContainer, 0.35)! : cs.primary;
    final titleStyle = theme.textTheme.titleSmall!.copyWith(fontWeight: FontWeight.w600, color: cs.onSurface);
    final textStyle = theme.textTheme.bodySmall!.copyWith(color: cs.onSurfaceVariant);
    final timeStyle = theme.textTheme.titleMedium!.copyWith(
      color: blue,
      fontWeight: FontWeight.w700,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    return MergeSemantics(
      child: Container(
        padding: const EdgeInsetsDirectional.fromSTEB(10, 10, 14, 10),
        decoration: BoxDecoration(
          color: dark ? cs.surfaceContainerHigh : cs.primary.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(14),
        ),
        child: LayoutBuilder(
          builder: (context, c) {
            final below = time.isNotEmpty && _timeBelow(context, c.maxWidth, title, titleStyle, textStyle, timeStyle);
            final clock = Semantics(
              label: '${l.urgentReqWaitTime} $time',
              child: ExcludeSemantics(child: Text(time, style: timeStyle)),
            );
            return Row(
              children: [
                const SizedBox.square(
                  dimension: glyph,
                  child: OverflowBox(
                    minWidth: badge,
                    maxWidth: badge,
                    minHeight: badge,
                    maxHeight: badge,
                    child: IconBadge(icon: AppIcons.duoSearch, size: badge),
                  ),
                ),
                const SizedBox(width: _gap),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Eng uzun so'z ham sig'adi (juda tor joyda shrift biroz kichrayadi).
                      FitText(title, style: titleStyle, minScale: 0.7),
                      if (text.isNotEmpty) ...[
                        const SizedBox(height: 1),
                        FitText(text, style: textStyle, minScale: 0.7),
                      ],
                      if (below) ...[const SizedBox(height: 4), clock],
                    ],
                  ),
                ),
                if (time.isNotEmpty && !below) ...[const SizedBox(width: _timeGap), clock],
              ],
            );
          },
        ),
      ),
    );
  }

  /// Vaqt matn ostiga tushadimi: eng uzun so'z vaqt yonida sig'maydi yoki
  /// matn vaqt yonida ostidagidan ko'proq qator egallaydi.
  bool _timeBelow(
    BuildContext context,
    double width,
    String title,
    TextStyle titleStyle,
    TextStyle textStyle,
    TextStyle timeStyle,
  ) {
    final scaler = MediaQuery.textScalerOf(context);
    final direction = Directionality.of(context);
    TextPainter paint(String s, TextStyle st, [double max = double.infinity]) => TextPainter(
      text: TextSpan(text: s, style: st),
      textDirection: direction,
      textScaler: scaler,
    )..layout(maxWidth: max);
    double measure(String s, TextStyle st, {bool word = false}) {
      if (s.isEmpty) return 0;
      final p = paint(s, st);
      final w = word ? p.minIntrinsicWidth : p.width;
      p.dispose();
      return w;
    }

    int lines(String s, TextStyle st, double max) {
      if (s.isEmpty) return 0;
      final p = paint(s, st, max);
      final n = p.computeLineMetrics().length;
      p.dispose();
      return n;
    }

    final full = width - glyph - _gap;
    final room = full - _timeGap - measure(time, timeStyle);
    if (math.max(measure(title, titleStyle, word: true), measure(text, textStyle, word: true)) > room) return true;
    final beside = lines(title, titleStyle, room) + lines(text, textStyle, room);
    final under = lines(title, titleStyle, full) + lines(text, textStyle, full) + 1;
    return beside > under;
  }
}
