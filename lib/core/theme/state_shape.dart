import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Rasmi (PNG) yo'q holat belgilari — kod bilan, `assets/images/glyphs/`
/// uslubida chiziladi: 160 birlikli to'rda, qalin tekis shakl, burchaklari
/// yumaloq, ichki detallari shaffof (ikkinchi rang yo'q).
///
/// [paint] chizuvchi qatlam (`saveLayer`) ichida chaqiriladi: shaffof
/// teshiklar `BlendMode.dstOut` bilan o'yiladi.
enum StateShape {
  /// Lupa: qalin halqa (oynasi shaffof) va yumaloq dasta — qidiruv.
  magnifier,

  /// Doira ichida o'yilgan "×" — bekor qilingan ([checkCircle] juftligi).
  xCircle,

  /// Doira ichida o'yilgan "✓" — tayyor, tasdiqlandi. `SuccessBadge` ham shu
  /// shaklni "✓" chizilib boradigan qilib chizadi.
  checkCircle,

  /// Soat: qalin halqa va ikki mil. Harakatda butun soat emas, millari
  /// "chiq-chiq" yuradi ([paint] `hands`).
  clock,

  /// Kalit: teshikli halqa, sterjen va ikki tish.
  key,

  /// Internet yo'q (2026-11-20, foydalanuvchi: "internet o'chiq — belgisi
  /// jonli bo'lsin"): Wi-Fi nuqtasi, uch yoy va ustidan qiya chiziq. Harakatda
  /// ([paint] `phase`) chiziq yig'iladi, yoylar signal izlagandek pastdan
  /// yuqoriga ikki marta navbat bilan yonadi, so'ng hammasi qaytadi va chiziq
  /// yana tortiladi — "aloqa topilmadi".
  wifiOff;

  /// Lupa oynasining markazi va radiusi (160 birlik).
  static const _lens = Offset(60, 60);
  static const _lensOuter = 56.0;
  static const _lensInner = 34.0;

  /// Lupa oynasi markazi belgi qutisiga nisbatan (0..1) — qiyshayish shu
  /// nuqta atrofida.
  static const lensPivot = Offset(60 / 160, 60 / 160);

  /// "✓" chizig'i (160 birlik; `glyphs/done_badge.png` dagi bilan bir xil).
  static final Path _check = Path()
    ..moveTo(46, 80)
    ..lineTo(70, 104)
    ..lineTo(118, 56);

  /// Bir "chiq"da daqiqa mili qancha yuradi (radian).
  static const tickAngle = math.pi / 6;

  /// Shaffof oynaning ichki doirasi ([box] — belgi qutisi), lupa bo'lmasa null.
  Rect? lens(Rect box) {
    if (this != magnifier) return null;
    final k = box.width / 160;
    return Rect.fromCircle(center: box.topLeft + _lens * k, radius: _lensInner * k);
  }

  /// Shaklni [box] ga to'ldirib, [color] bilan chizadi.
  ///
  /// [hands] — soat millari necha "chiq" yurgani (0 — tinch: daqiqa mili
  /// 12 da, soat mili 4 da). [check] — "✓" qancha chizilgani (0..1).
  /// [phase] — [wifiOff] harakatining qayeri (0 va 1 — tinch: yoylar to'liq,
  /// chiziq tortilgan).
  void paint(Canvas canvas, Rect box, Color color, {double hands = 0, double check = 1, double phase = 0}) {
    final k = box.width / 160;
    canvas.save();
    canvas.translate(box.left, box.top);
    canvas.scale(k, k);
    final fill = Paint()
      ..color = color
      ..isAntiAlias = true;
    // O'yiladigan chiziq (`dstOut`): faqat shaffofligi muhim.
    Paint line(double width, {bool cut = false}) => Paint()
      ..color = cut ? const Color.fromRGBO(0, 0, 0, 1) : color
      ..blendMode = cut ? BlendMode.dstOut : BlendMode.srcOver
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    switch (this) {
      case magnifier:
        canvas.drawPath(
          Path()
            ..fillType = PathFillType.evenOdd
            ..addOval(Rect.fromCircle(center: _lens, radius: _lensOuter))
            ..addOval(Rect.fromCircle(center: _lens, radius: _lensInner)),
          fill,
        );
        canvas.drawLine(const Offset(100, 100), const Offset(146, 146), line(28));
      case xCircle:
        canvas.drawCircle(const Offset(80, 80), 80, fill);
        canvas.drawLine(const Offset(55, 55), const Offset(105, 105), line(22, cut: true));
        canvas.drawLine(const Offset(105, 55), const Offset(55, 105), line(22, cut: true));
      case checkCircle:
        canvas.drawCircle(const Offset(80, 80), 80, fill);
        final d = check.clamp(0.0, 1.0);
        if (d >= 1) {
          canvas.drawPath(_check, line(21, cut: true));
        } else if (d > 0) {
          final m = _check.computeMetrics().first;
          canvas.drawPath(m.extractPath(0, m.length * d), line(21, cut: true));
        }
      case clock:
        canvas.drawPath(
          Path()
            ..fillType = PathFillType.evenOdd
            ..addOval(Rect.fromCircle(center: const Offset(80, 80), radius: 79))
            ..addOval(Rect.fromCircle(center: const Offset(80, 80), radius: 58)),
          fill,
        );
        // Daqiqa mili har "chiq"da 30° yuradi, soat mili — 12 marta sekin.
        const c = Offset(80, 80);
        Offset at(double angle, double r) => c + Offset(math.sin(angle) * r, -math.cos(angle) * r);
        canvas.drawLine(c, at(math.pi * 2 / 3 + hands * tickAngle / 12, 29), line(14));
        canvas.drawLine(c, at(hands * tickAngle, 40), line(14));
      case key:
        // Gorizontal kalit, so'ng 40° burilgan (halqa chap-yuqorida, uchi
        // o'ng-pastda) — 160 qutini deyarli to'liq egallaydi.
        canvas.translate(80, 80);
        canvas.rotate(math.pi * 40 / 180);
        canvas.translate(-81, -80);
        canvas.drawPath(
          Path()
            ..fillType = PathFillType.evenOdd
            ..addOval(Rect.fromCircle(center: const Offset(46, 80), radius: 46))
            ..addOval(Rect.fromCircle(center: const Offset(46, 80), radius: 18)),
          fill,
        );
        canvas.drawLine(const Offset(86, 80), const Offset(145, 80), line(30));
        canvas.drawRRect(RRect.fromLTRBR(102, 86, 122, 121, const Radius.circular(7)), fill);
        canvas.drawRRect(RRect.fromLTRBR(127, 86, 146, 112, const Radius.circular(7)), fill);
      case wifiOff:
        final w = wifiAt(phase);
        Paint ink(double a, [double width = 0]) => Paint()
          ..color = color.withValues(alpha: color.a * a.clamp(0.0, 1.0))
          ..isAntiAlias = true
          ..style = width > 0 ? PaintingStyle.stroke : PaintingStyle.fill
          ..strokeWidth = width
          ..strokeCap = StrokeCap.round;
        canvas.drawCircle(_wifiCentre, 13, ink(w.levels[0]));
        for (var i = 0; i < _wifiRadii.length; i++) {
          final r = _wifiRadii[i];
          canvas.drawArc(
            Rect.fromCircle(center: _wifiCentre, radius: r),
            _wifiStart,
            _wifiSweep,
            false,
            ink(w.levels[i + 1], 19),
          );
        }
        if (w.cross > 0) {
          final m = _wifiSlash.computeMetrics().first;
          final part = m.extractPath(0, m.length * w.cross);
          // Avval chiziq atrofi o'yiladi (yoylar uziladi), keyin chiziqning o'zi.
          canvas.drawPath(part, line(40, cut: true));
          canvas.drawPath(part, line(19));
        }
    }
    canvas.restore();
  }

  /// [wifiOff]: markaz (nuqta), yoylar radiusi va burchaklari (160 birlik).
  static const _wifiCentre = Offset(80, 124);
  static const _wifiRadii = [36.0, 66.0, 96.0];
  static const _wifiStart = -math.pi / 2 - math.pi * 52 / 180;
  static const _wifiSweep = math.pi * 104 / 180;
  static final Path _wifiSlash = Path()
    ..moveTo(26, 20)
    ..lineTo(136, 142);

  /// [wifiOff] holati: nuqta va uch yoy yorqinligi (0..1) va qiya chiziq
  /// qancha tortilgani (0..1). [phase] 0 va 1 da — tinch holat (hammasi to'liq);
  /// orada: chiziq yig'iladi (0–0,12), yoylar xiralashib, signal izlagandek
  /// pastdan yuqoriga ikki marta navbat bilan yonadi (0,12–0,72), keyin
  /// hammasi qaytadi va chiziq yana tortiladi (0,72–0,9). Sakrashsiz.
  static ({List<double> levels, double cross}) wifiAt(double phase) {
    final p = phase.clamp(0.0, 1.0);
    double seg(double a, double b) => ((p - a) / (b - a)).clamp(0.0, 1.0);
    double smooth(double x) => x * x * (3 - 2 * x);
    const dim = 0.22;
    // Yoylar: tinch → xira (chiziq yig'ilganda), oxirida yana to'liq.
    final base = p < 0.5 ? 1 - (1 - dim) * smooth(seg(0, 0.12)) : dim + (1 - dim) * smooth(seg(0.72, 0.9));
    // Izlash oynasi (chetlarida silliq ochiladi va yopiladi).
    final window = smooth(seg(0.12, 0.18)) * (1 - smooth(seg(0.66, 0.72)));
    final sweep = (seg(0.12, 0.72) * 2) % 1.0;
    // Har to'lqin aylanma ichida to'liq yonib-o'chadi (markazlari 0,2…0,8,
    // yarim eni 0,18) — ikki aylanma ulanadigan joyda sakrash yo'q.
    double pulse(double d) => d.abs() >= 0.18 ? 0 : 0.5 * (1 + math.cos(math.pi * d / 0.18));
    final levels = [for (var i = 0; i < 4; i++) base + (1 - dim) * window * pulse(sweep - (0.2 + 0.2 * i))];
    final cross = p < 0.5 ? 1 - smooth(seg(0, 0.12)) : smooth(seg(0.72, 0.9));
    return (levels: [for (final l in levels) l.clamp(0.0, 1.0)], cross: cross);
  }
}
