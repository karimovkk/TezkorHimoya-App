import 'dart:math' as math;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_icons.dart';

/// Ish kuzatuvi ranglari (foydalanuvchi tasdiqlagan "Jarayondagi ishlar"
/// kartasi, 2026-11-16): o'tilgan qadam — to'q doira, ichida karta rangidagi
/// belgi; hozirgisi — ko'k doira, ichida oq belgi; keyingisi — och kulrang
/// doira va belgi, nomi kulrang (o'qilishi uchun to'liq kulrang).
class CaseStepPalette {
  const CaseStepPalette._({
    required this.card,
    required this.ink,
    required this.active,
    required this.onActive,
    required this.rail,
    required this.later,
    required this.laterText,
  });

  /// Karta foni (o'tilgan doira ichidagi belgi shu rangda — "o'yilgan").
  final Color card;

  /// O'tilgan qadam: doira, chiziq va nom.
  final Color ink;

  /// Hozirgi qadam: doira, nom va halqa.
  final Color active;

  /// Hozirgi doira ichidagi belgi.
  final Color onActive;

  /// Hali yetilmagan chiziq va keyingi qadam doirasi.
  final Color rail;

  /// Keyingi qadam doirasidagi belgi (och kulrang — "hali yetilmagan").
  final Color later;

  /// Keyingi qadam nomi: to'liq kulrang ([ColorScheme.onSurfaceVariant]) —
  /// matn kontrasti ≥ 4.5:1 (rang qoidasi 7); doira va belgi och qoladi.
  final Color laterText;

  factory CaseStepPalette.of(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final card = dark ? cs.surfaceContainerLow : cs.surface;
    return CaseStepPalette._(
      card: card,
      ink: cs.onSurface,
      active: cs.primary,
      onActive: cs.onPrimary,
      rail: Color.alphaBlend(cs.onSurface.withValues(alpha: dark ? 0.14 : 0.08), card),
      later: cs.onSurfaceVariant.withValues(alpha: dark ? 0.6 : 0.55),
      laterText: cs.onSurfaceVariant,
    );
  }
}

/// Qadam doirasining holati.
enum CaseNodeState { passed, current, later }

/// Bitta qadam doirasi: ichida holat belgisi (`assets/images/statuses/`).
///
/// - hozirgi qadam atrofida yengil nur; [ring] berilsa — nur o'rnida
///   kamayuvchi halqa: shu holat muddatidan qolgan ulush (1 — to'liq vaqt,
///   0 — tugadi), masalan mutaxassis javobi, tanlov yoki baholash vaqti;
/// - [closed] — bekor qilingan buyurtma: kulrang doira, ichida "×";
/// - [reach] (0..1) — kuzatuv ochilayotganda doira rang olish ulushi;
/// - [image] — belgi rasmi o'rniga boshqasi (bir rangli, shaffof fonli PNG;
///   masalan, Tezkor advokatda 2-qadam — advokat, hamyon emas). null —
///   [index] bo'yicha holat belgisi ([CaseStepTrack.keys]).
///
/// Joy o'lchami — [size] + ikki tomondan nur ([haloOf]).
class CaseStepNode extends StatelessWidget {
  const CaseStepNode({
    super.key,
    required this.index,
    required this.state,
    this.size = CaseStepTrack.nodeSize,
    this.ring,
    this.closed = false,
    this.reach = 1,
    this.image,
  });

  /// Qadam tartibi (0..3): belgisi shundan ([image] berilmasa).
  final int index;
  final CaseNodeState state;
  final double size;
  final double? ring;
  final bool closed;
  final double reach;

  /// Belgi rasmi (asset yo'li); null — holat belgisi.
  final String? image;

  /// Nur (yoki halqa) uchun har tomondan joy.
  static double haloOf(double size) => size * CaseStepTrack.halo / CaseStepTrack.nodeSize;

  @override
  Widget build(BuildContext context) {
    final p = CaseStepPalette.of(context);
    final halo = haloOf(size);
    final now = state == CaseNodeState.current && !closed;
    final t = reach.clamp(0.0, 1.0);
    final target = switch (state) {
      CaseNodeState.passed => p.ink,
      CaseNodeState.current => p.active,
      CaseNodeState.later => p.rail,
    };
    final glyphTarget = switch (state) {
      CaseNodeState.passed => p.card,
      CaseNodeState.current => p.onActive,
      CaseNodeState.later => p.later,
    };
    final fill = closed ? p.rail : Color.lerp(p.rail, target, state == CaseNodeState.later ? 1 : t)!;
    final glyph = closed ? p.later : Color.lerp(p.later, glyphTarget, state == CaseNodeState.later ? 1 : t)!;
    final ringValue = ring;
    final inner = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: fill,
        shape: BoxShape.circle,
        // Hozirgi qadam: atrofida yengil nur (halqa bo'lmasa).
        boxShadow: now && ringValue == null && t > 0
            ? [
                BoxShadow(
                  color: p.active.withValues(alpha: 0.18 * t),
                  spreadRadius: halo,
                ),
              ]
            : null,
      ),
      child: closed
          ? Icon(AppIcons.close, size: size * 0.46, color: glyph)
          : Image.asset(
              image ?? CaseStepTrack.image(CaseStepTrack.keys[index.clamp(0, CaseStepTrack.steps - 1)]),
              width: size * CaseStepTrack.iconSize / CaseStepTrack.nodeSize,
              height: size * CaseStepTrack.iconSize / CaseStepTrack.nodeSize,
              color: glyph,
              colorBlendMode: BlendMode.srcIn,
              filterQuality: FilterQuality.medium,
              excludeFromSemantics: true,
            ),
    );
    if (!now || ringValue == null) {
      return SizedBox.square(
        dimension: size + halo * 2,
        child: Center(child: inner),
      );
    }
    return SizedBox.square(
      dimension: size + halo * 2,
      child: CustomPaint(
        painter: CaseRingPainter(
          fraction: ringValue,
          color: p.active.withValues(alpha: t),
          track: p.active.withValues(alpha: 0.16 * t),
          stroke: size * 3 / CaseStepTrack.nodeSize,
        ),
        child: Center(child: inner),
      ),
    );
  }
}

/// Kamayuvchi halqa: soat 12 dan boshlab soat yo'nalishida qolgan ulush.
class CaseRingPainter extends CustomPainter {
  CaseRingPainter({required this.fraction, required this.color, required this.track, this.stroke = 3});

  final double fraction;
  final Color color;
  final Color track;
  final double stroke;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2 - stroke / 2;
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..color = track,
    );
    final f = fraction.clamp(0.0, 1.0);
    if (f <= 0) return;
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: r),
      -math.pi / 2,
      2 * math.pi * f,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(CaseRingPainter old) =>
      old.fraction != fraction || old.color != color || old.track != track || old.stroke != stroke;
}

/// 4 qadamli ish kuzatuvi (foydalanuvchi namunasi, 2026-11-16; uchinchi
/// variant — "iconlarni statusdagi dumaloqning ichiga"; 2026-11-20 dan bosh
/// sahifa va Buyurtmalarda bitta vidjet):
///
/// - har qadam — chiziq ustidagi doira ([CaseStepNode]), belgisi doiraning
///   ichida; ostida qisqa nomi (o'rtada). Qadamlar karta chetidan chetigacha;
/// - chiziq o'tilgan qismda to'q, hozirgi qadamga kirishda to'qdan ko'kka
///   o'tadi, qolgani kulrang;
/// - [ring] — hozirgi doira atrofida nur o'rnida kamayuvchi halqa (muddatli
///   holat); [allPassed] — yakunlangan ish: hamma qadam o'tilgan (to'q).
///
/// Birinchi ko'rinishda chiziq chapdan hozirgi qadamgacha to'ladi va doiralar
/// navbat bilan rang oladi ("Harakatni kamaytirish"da darhol). Ekran o'quvchi
/// uchun [semanticsLabel] (masalan, "3/4 · Mutaxassis ishlamoqda").
///
/// [images] — qadam belgilari o'rniga boshqalari (4 ta, tartibda; masalan,
/// Tezkor advokat: so'rov, advokat, konsultatsiya kanali, natija). null —
/// holat belgilari ([keys]): bosh sahifa va Buyurtmalar o'zgarmaydi.
class CaseStepTrack extends StatelessWidget {
  const CaseStepTrack({
    super.key,
    required this.step,
    required this.labels,
    required this.semanticsLabel,
    this.ring,
    this.allPassed = false,
    this.images,
  });

  /// Hozirgi qadam: 1..4.
  final int step;

  /// Qadam nomlari (4 ta): so'rov, qabul, jarayonda, natija.
  final List<String> labels;
  final String semanticsLabel;
  final double? ring;
  final bool allPassed;

  /// Qadam belgilari (asset yo'llari, 4 ta); null — holat belgilari.
  final List<String>? images;

  static const steps = 4;
  static const nodeSize = 42.0;
  static const iconSize = 22.0;
  static const lineHeight = 4.0;

  /// Hozirgi qadam doirasi atrofidagi nur (halqa) kengligi.
  static const halo = 5.0;
  static const _labelFont = 12.0;

  /// Teng ustunlarda har nomning ikki chetidagi bo'sh joy: qo'shni nomlar
  /// orasida kamida 2 × shuncha (10 pt) — "Запрос Принятие" bir ibora bo'lib
  /// o'qilmasin. Eng uzun so'z shu joyga [_minScale] dan kichraymasdan
  /// sig'masa (320 pt, ×2 matn) — [_minInset] gacha toraytiriladi (oraliq ≥ 8 pt).
  static const _labelInset = 5.0;
  static const _minInset = 4.0;

  /// Nom shriftining eng kichik ulushi (12 pt × 0,42; ×2 matnda ~10 pt) — eng
  /// tor holatda ham ("Jarayonda", "Жараёнда", 320 pt, ×2) so'z bo'linmaydi va
  /// nomlar orasida ≥ 8 pt qoladi (harflar orasidagi masofa kichraymaydi).
  static const _minScale = 0.42;
  static const _minGap = 8.0;
  static const _duration = Duration(milliseconds: 900);

  /// Qadam belgilari tartibda: so'rov, qabul, ish, natija.
  static const keys = ['request', 'accept', 'work', 'done'];

  static String image(String key) => 'assets/images/statuses/$key.png';

  @override
  Widget build(BuildContext context) {
    assert(images == null || images!.length == steps, 'CaseStepTrack.images: $steps ta belgi kerak');
    final theme = Theme.of(context);
    final p = CaseStepPalette.of(context);
    final current = allPassed ? steps : (step.clamp(1, steps) - 1);
    final still = MediaQuery.disableAnimationsOf(context) || MediaQuery.reduceMotionOf(context);
    final base = theme.textTheme.bodySmall?.copyWith(fontSize: _labelFont, height: 1.2);
    final end = math.min(current, steps - 1).toDouble();
    return Semantics(
      container: true,
      label: semanticsLabel,
      child: ExcludeSemantics(
        child: LayoutBuilder(
          builder: (context, c) {
            final g = _geometry(context, labels, base, c.maxWidth);
            Color tone(int i) => i == current ? p.active : (i < current ? p.ink : p.laterText);
            // Har qadam o'z ustunida: doira va nom bir chiziqda o'rtada.
            Widget row(Widget Function(int i) cell, {CrossAxisAlignment align = CrossAxisAlignment.center}) => Row(
              crossAxisAlignment: align,
              children: [
                for (var i = 0; i < steps; i++) ...[
                  if (i > 0) SizedBox(width: g.gap),
                  SizedBox(width: g.widths[i], child: cell(i)),
                ],
              ],
            );
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: nodeSize + halo * 2,
                  child: TweenAnimationBuilder<double>(
                    // -0.5: birinchi doira ham ko'z oldida rang oladi.
                    tween: Tween(begin: still ? end : -0.5, end: end),
                    duration: still ? Duration.zero : _duration,
                    curve: Curves.easeOutCubic,
                    builder: (context, v, _) {
                      // 0 — hali yetmagan, 1 — yetgan: chiziq doiraga yaqinlashganda rang oladi.
                      double reached(int i) => i <= current ? ((v - (i - 0.5)) / 0.5).clamp(0.0, 1.0) : 0.0;
                      return CustomPaint(
                        painter: _LinePainter(
                          progress: v,
                          centers: g.centers,
                          current: current,
                          ink: p.ink,
                          active: p.active,
                          rail: p.rail,
                        ),
                        child: row(
                          (i) => Center(
                            child: CaseStepNode(
                              index: i,
                              state: i < current
                                  ? CaseNodeState.passed
                                  : (i == current ? CaseNodeState.current : CaseNodeState.later),
                              ring: i == current ? ring : null,
                              reach: reached(i),
                              image: images?[i],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 4),
                row(
                  align: CrossAxisAlignment.start,
                  (i) => Padding(
                    padding: EdgeInsets.symmetric(horizontal: g.inset),
                    child: Text(
                      labels[i],
                      maxLines: g.oneLine ? 1 : 3,
                      softWrap: !g.oneLine,
                      textAlign: TextAlign.center,
                      style: base?.copyWith(
                        fontSize: _labelFont * g.scale,
                        color: tone(i),
                        fontWeight: i <= current ? FontWeight.w700 : FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  /// Ustunlar joylashuvi. Odatda (nomlar bir qatorga sig'sa) qadamlar karta
  /// chetidan chetigacha yoyiladi: har ustun o'z doirasi va nomi kengligida,
  /// birinchisi chap chetda, oxirgisi o'ng chetda, oralig'i teng. Sig'masa
  /// (tor ekran, katta matn) — 4 teng ustun, nom bir necha qatorda, eng uzun
  /// so'z sig'magudek bo'lsa shrift kichrayadi; qo'shni nomlar orasida kamida
  /// 2 × [_labelInset] (eng tor holatda 2 × [_minInset]).
  static _Geometry _geometry(BuildContext context, List<String> labels, TextStyle? style, double width) {
    const node = nodeSize + halo * 2;
    final widths = <double>[];
    for (final text in labels) {
      final painter = TextPainter(
        text: TextSpan(
          text: text,
          style: style?.copyWith(fontWeight: FontWeight.w700),
        ),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
        maxLines: 1,
      )..layout();
      widths.add(math.max(node, painter.width.ceilToDouble() + 2));
      painter.dispose();
    }
    final used = widths.fold<double>(0, (a, b) => a + b);
    if (used + _minGap * (steps - 1) <= width) {
      return _Geometry(widths: widths, gap: (width - used) / (steps - 1), scale: 1, oneLine: true, inset: 0);
    }
    final column = width / steps;
    var inset = _labelInset;
    var scale = _shrinkToFit(context, labels, style, column - inset * 2);
    // Nom eng kichik shriftda ham sig'masa — chetdagi bo'sh joy biroz toraytiriladi.
    while (inset > _minInset && !_fits(context, labels, style, scale, column - inset * 2)) {
      inset -= 1;
      scale = _shrinkToFit(context, labels, style, column - inset * 2);
    }
    return _Geometry(widths: List.filled(steps, column), gap: 0, scale: scale, oneLine: false, inset: inset);
  }

  /// Eng uzun so'z (qalin yozuvda, [k] shriftda) [width] ga sig'adimi.
  static bool _fits(BuildContext context, List<String> labels, TextStyle? style, double k, double width) =>
      _longestWord(context, labels, style, k) <= width;

  /// Eng uzun so'z kengligi (qalin yozuvda, [k] shriftda).
  static double _longestWord(BuildContext context, List<String> labels, TextStyle? style, double k) {
    var w = 0.0;
    for (final text in labels) {
      final painter = TextPainter(
        text: TextSpan(
          text: text,
          style: style?.copyWith(fontSize: _labelFont * k, fontWeight: FontWeight.w700),
        ),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
      )..layout();
      w = math.max(w, painter.minIntrinsicWidth);
      painter.dispose();
    }
    return w;
  }

  /// Shrift koeffitsienti: eng uzun so'z (qalin yozuvda) [width] ga sig'adi.
  static double _shrinkToFit(BuildContext context, List<String> labels, TextStyle? style, double width) {
    double longest(double k) => _longestWord(context, labels, style, k);

    var k = 1.0;
    var w = longest(k);
    // Harflar orasidagi masofa kichraymaydi — bir necha marta qayta o'lchanadi.
    for (var pass = 0; pass < 3 && w > width && k > _minScale; pass++) {
      k = (k * width / w * 0.99).clamp(_minScale, 1.0);
      w = longest(k);
    }
    return k;
  }
}

/// Doiralar ortidagi chiziq. [progress] — to'lishi qadam birligida (0 — birinchi
/// doira, 3 — oxirgisi). [current] = 4 — hamma qadam o'tilgan (butunlay to'q).
class _LinePainter extends CustomPainter {
  _LinePainter({
    required this.progress,
    required this.centers,
    required this.current,
    required this.ink,
    required this.active,
    required this.rail,
  });

  final double progress;

  /// Doiralar markazi (x) — ustunlar o'rtasi.
  final List<double> centers;
  final int current;
  final Color ink;
  final Color active;
  final Color rail;

  @override
  void paint(Canvas canvas, Size size) {
    const n = CaseStepTrack.steps;
    const line = CaseStepTrack.lineHeight;
    final cy = size.height / 2;
    double cx(int i) => centers[i.clamp(0, n - 1)];
    // Chiziq to'lishi: butun qism — o'tilgan doiralar, kasr — keyingisigacha.
    double at(double v) {
      if (v <= 0) return cx(0);
      if (v >= n - 1) return cx(n - 1);
      final i = v.floor().clamp(0, n - 2);
      return cx(i) + (cx(i + 1) - cx(i)) * (v - i);
    }

    canvas.drawRRect(
      RRect.fromLTRBR(cx(0), cy - line / 2, cx(n - 1), cy + line / 2, const Radius.circular(line / 2)),
      Paint()..color = rail,
    );
    final end = at(progress);
    if (end <= cx(0)) return;
    final rect = RRect.fromLTRBR(cx(0), cy - line / 2, end, cy + line / 2, const Radius.circular(line / 2));
    if (current >= n) {
      // Hammasi o'tilgan: butunlay to'q.
      canvas.drawRRect(rect, Paint()..color = ink);
      return;
    }
    // O'tilgan qism to'q, hozirgi qadamga kirishda to'qdan ko'kka o'tadi.
    final from = current > 0 ? cx(current - 1) : cx(0);
    canvas.drawRRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          colors: [ink, ink, active],
          stops: [0, (from - cx(0)) / math.max(1, cx(current) - cx(0)), 1],
        ).createShader(Rect.fromLTRB(cx(0), 0, math.max(cx(current), cx(0) + 1), 1)),
    );
  }

  @override
  bool shouldRepaint(_LinePainter old) =>
      old.progress != progress ||
      !listEquals(old.centers, centers) ||
      old.current != current ||
      old.ink != ink ||
      old.active != active ||
      old.rail != rail;
}

/// Ustunlar: kengliklari, oralig'i, nom shrifti koeffitsienti va (teng
/// ustunlarda) nomning ikki chetidagi bo'sh joy.
class _Geometry {
  _Geometry({required this.widths, required this.gap, required this.scale, required this.oneLine, required this.inset});

  final List<double> widths;
  final double gap;
  final double scale;
  final bool oneLine;
  final double inset;

  List<double> get centers {
    final out = <double>[];
    var x = 0.0;
    for (final w in widths) {
      out.add(x + w / 2);
      x += w + gap;
    }
    return out;
  }
}
