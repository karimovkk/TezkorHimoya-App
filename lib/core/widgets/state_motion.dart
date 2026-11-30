import 'dart:math' as math;

import 'package:tezkor_himoya_app/core/widgets/state_curves.dart';
import 'package:tezkor_himoya_app/core/widgets/state_pose.dart';

typedef _C = StateCurves;

/// Holat belgisining harakati (foydalanuvchi talabi, 2026-11-19: ma'lumot
/// yo'qligi sababli chiqadigan belgi o'z ma'nosiga mos qimirlasin — masalan,
/// lupa nimanidir qidirayotgandek yuradi).
///
/// Har harakatning faol qismi ([active]) bor; undan keyin dam — kadr
/// so'ralmaydi (umumiy "yurak urishi" `StateBeat` navbatdagi aylanishni
/// boshlaydi). [pose] — faol qism ichidagi vaqtning (0..1) sof funksiyasi:
/// 0 da va 1 da tinch holat ([StatePose.rest]; [flip] — 180° burilgan,
/// shakl o'zi simmetrik), shuning uchun to'xtashda sakrash yo'q.
///
/// Tayanch nuqta ([pivotX], [pivotY]) — belgi qutisiga nisbatan (0..1):
/// burilish va kattalashish shu nuqta atrofida (`StateGlyph.pivot` o'zgartira oladi).
enum StateMotion {
  /// Lupa sakkizlik (∞) yo'l bo'ylab yuradi, yo'nalishiga qiyshayadi,
  /// oynasidan yaltirash o'tadi — "qidiryapti" (foydalanuvchi namunasi).
  search(2400, 0.5, 0.5),

  /// Qulf pastki markazi atrofida silkinadi va biroz sakraydi — kimdir
  /// yopiq eshikni ochmoqchi.
  lock(900, 0.5, 1),

  /// Qo'ng'iroqcha tepasidan osilib chayqaladi, ikki yonida tovush yoylari.
  ring(1400, 0.5, 0.04),

  /// Xabar pufagi ohista sakraydi, yonida uch nuqtali kichik pufak — "yozmoqda…".
  typing(1800, 0.5, 1),

  /// Yulduz (kubok, toj, sertifikat) yengil chayqalib kattalashadi, atrofida
  /// uchta uchqun navbat bilan chaqnaydi.
  twinkle(1600, 0.5, 0.5),

  /// Qum soat 180° ag'dariladi (oxirida biroz o'tib ketib, joyiga tushadi).
  flip(1000, 0.5, 0.5),

  /// Chaqmoq "zaryad oladi": kattalashib-kichrayadi, titraydi, uchqun chiziqlari.
  zap(800, 0.5, 0.5),

  /// Quloqchin avval chapga, keyin o'ngga egilib "tinglaydi", o'sha tomonda
  /// tovush to'lqinlari.
  listen(2000, 0.5, 0.92),

  /// Tasdiq belgisi prujinadek "otiladi", atrofida qisqa nurlar chaqnab tarqaladi.
  pop(1200, 0.5, 0.5),

  /// Osilgan narsa (yorliq, tarozi) mayatnikdek tebranadi.
  swing(1600, 0.5, 0.04),

  /// Kalit qulfdagidek o'z o'qida buriladi va qaytadi.
  turn(1200, 0.5, 0.5),

  /// Soat "chiq-chiq": kod bilan chizilgan soatda mili ikki marta "chiq" etib
  /// yuradi (soat o'zi joyida, har "chiq"da yengil turtiladi); tarix belgisi
  /// ikki marta qisqa, aniq buriladi.
  tick(1000, 0.5, 0.5),

  /// Taqvim varag'i yuqori chetidan ochilib-yopiladi.
  calendar(1100, 0.5, 0.02),

  /// Odam (jamoa, portfel) sakraydi: o'tirib olish, cho'zilish, qo'nishda ezilish.
  hop(1000, 0.5, 1),

  /// Diqqat: yonga uch marta silkinish (xato, bekor qilingan).
  shake(700, 0.5, 0.5),

  /// Telefon titraydi (kod kelyapti) — yumshoq, mayda silkinish.
  buzz(600, 0.5, 0.5),

  /// Internet yo'q (Wi-Fi, [StateShape.wifiOff]): chiziq yig'iladi, yoylar
  /// signal izlagandek ikki marta navbat bilan yonadi, chiziq qaytib tortiladi
  /// va belgi bir zum "tushib" qoladi (aloqa topilmadi).
  offline(2200, 0.5, 0.78),

  /// Qog'oz samolyot yuqori-o'ngga uchib ketmoqchi bo'ladi va qaytadi.
  send(1000, 0.5, 0.5),

  /// Qo'l siqish: ikki marta yuqori-past.
  handshake(1000, 0.5, 0.5),

  /// Sirena ikki marta "urib" yonadi.
  alarm(1000, 0.5, 1),

  /// Standart (hujjat, chek, papka, bo'sh quti…): ohista suzadi, biroz
  /// qiyshayadi, ustidan bir marta yorug'lik o'tadi.
  float(2600, 0.5, 0.5);

  const StateMotion(this._ms, this.pivotX, this.pivotY);

  final int _ms;

  /// Tayanch nuqta belgi qutisida (0..1).
  final double pivotX;
  final double pivotY;

  /// Faol qism davomiyligi (keyin — dam).
  Duration get active => Duration(milliseconds: _ms);

  /// Eng uzun faol qism: umumiy aylanish shundan kamida 1 s uzun.
  static Duration get longest => StateMotion.values.map((m) => m.active).reduce((a, b) => a > b ? a : b);

  /// Faol qism oxirida belgi 180° burilgan holda qoladi ([flip]): keyingi
  /// aylanish shu holatdan davom etadi.
  bool get halfTurn => this == flip;

  /// Natija keyingi aylanishga o'tadi: qum soat ag'darilgan holda qoladi,
  /// soat millari yurgan joyidan davom etadi (orqaga qaytmaydi).
  bool get carriesOver => this == flip || this == tick;

  /// 3D qiyshayishdagi yaqinlik (perspektiva) kuchi — belgi eniga nisbatan.
  /// Taqvim varag'i yumshoqroq: aks holda pastki cheti "baliq ko'zi"dek kengayadi.
  double get depth => this == calendar ? 0.28 : 0.45;

  /// Faol qism oxiridagi holat: [flip] uchun 180°, qolganlari — [StatePose.rest].
  StatePose get endPose => halfTurn ? const StatePose(angle: math.pi) : StatePose.rest;

  /// [tick]: [t] paytigacha soat mili necha "chiq" yurgan (0 → 2, har birida
  /// biroz o'tib ketib joyiga tushadi); boshqa harakatlarda 0.
  double ticks(double t) {
    if (this != tick) return 0;
    final x = _C.clamp01(t);
    return _C.backOut(_C.seg(x, 0.08, 0.2), 2.2) + _C.backOut(_C.seg(x, 0.54, 0.66), 2.2);
  }

  /// [t] (0..1, faol qism ichida) paytidagi holat.
  StatePose pose(double t) {
    final x = _C.clamp01(t);
    return switch (this) {
      search => _search(x),
      lock => StatePose(
        angle: 0.157 * _C.osc(x, 3) * _C.decay(x),
        dy: -0.035 * _C.bell(_C.seg(x, 0, 0.45)),
        lift: 0.4 * _C.bell(_C.seg(x, 0, 0.45)),
      ),
      ring => StatePose(angle: 0.28 * _C.osc(x, 3) * _C.decay(x, 1.5)),
      typing => _typing(x),
      twinkle => _twinkle(x),
      flip => StatePose(
        angle: math.pi * _C.backOut(_C.seg(x, 0, 0.88), 1.25),
        dy: -0.05 * _C.bell(_C.seg(x, 0, 0.8)),
        lift: _C.bell(_C.seg(x, 0, 0.8)),
      ),
      zap => _zap(x),
      listen => _listen(x),
      pop => _scaled(1 + 0.2 * _C.osc(x, 1.5) * _C.decay(x)),
      swing => StatePose(angle: 0.24 * _C.osc(x, 2) * _C.decay(x, 1.3)),
      turn => _turn(x),
      tick => _tick(x),
      calendar => _calendar(x),
      hop => _hop(x),
      shake => StatePose(dx: 0.05 * _C.osc(x, 3) * (1 - x), angle: 0.06 * _C.osc(x, 3) * (1 - x)),
      buzz => StatePose(dx: 0.016 * _C.osc(x, 9) * _C.bell(x), angle: 0.05 * _C.osc(x, 9) * _C.bell(x)),
      // Yoylar va chiziq shaklning o'zida (`StateShape.wifiAt`); bu yerda
      // izlash paytida biroz ko'tariladi, chiziq tushganda yengil "cho'kadi".
      offline => StatePose(
        dy: -0.03 * _C.bell(_C.seg(x, 0.1, 0.74)) + 0.02 * _C.bell(_C.seg(x, 0.84, 1)),
        scaleX: 1 + 0.05 * _C.bell(_C.seg(x, 0.8, 0.98)),
        scaleY: 1 - 0.04 * _C.bell(_C.seg(x, 0.8, 0.98)),
      ),
      send => _send(x),
      handshake => StatePose(dy: 0.035 * _C.osc(x, 2) * _C.arch(x), angle: 0.04 * _C.osc(x, 2) * _C.arch(x)),
      alarm => _alarm(x),
      float => StatePose(dy: -0.05 * _C.bell(x), angle: 0.045 * _C.osc(x, 1) * _C.arch(x), lift: _C.bell(x)),
    };
  }

  static StatePose _scaled(double s) => StatePose(scaleX: s, scaleY: s);

  /// Lupa: Gerono lemniskatasi (∞) — markazdan chiqib, o'ng va chap
  /// halqani aylanib, markazga qaytadi; tezlik boshida va oxirida nol.
  static StatePose _search(double t) {
    final th = 2 * math.pi * _C.ease(t);
    final lean = 1 + 0.04 * _C.bell(t);
    return StatePose(
      dx: 0.12 * math.sin(th),
      dy: 0.075 * math.sin(2 * th),
      // Gorizontal tezlik yo'nalishiga qiyshayadi (chekkalarda nol).
      angle: 0.2 * math.cos(th) * _C.arch(t),
      scaleX: lean,
      scaleY: lean,
    );
  }

  static StatePose _typing(double t) {
    final hop = _C.bell(_C.seg(t, 0, 0.3));
    final land = _C.bell(_C.seg(t, 0.26, 0.42));
    final end = _C.bell(_C.seg(t, 0.74, 0.96));
    return StatePose(dy: -0.035 * hop - 0.018 * end, scaleX: 1 + 0.035 * land, scaleY: 1 - 0.045 * land, lift: hop);
  }

  static StatePose _twinkle(double t) {
    final s = 1 + 0.12 * _C.bell(_C.seg(t, 0, 0.34));
    final u = _C.seg(t, 0.06, 0.8);
    return StatePose(angle: 0.12 * _C.osc(u, 2) * (1 - u), scaleX: s, scaleY: s);
  }

  static StatePose _zap(double t) {
    final double s;
    if (t < 0.22) {
      s = 1 + 0.14 * _C.ease(t / 0.22);
    } else if (t < 0.5) {
      s = 1.14 - 0.18 * _C.ease((t - 0.22) / 0.28);
    } else {
      s = 0.96 + 0.04 * _C.ease((t - 0.5) / 0.5);
    }
    final jitter = _C.bell(_C.seg(t, 0.12, 0.55));
    return StatePose(dx: 0.014 * _C.osc(t, 9) * jitter, angle: 0.035 * _C.osc(t, 7) * jitter, scaleX: s, scaleY: s);
  }

  static StatePose _listen(double t) {
    final side = _C.bell(_C.seg(t, 0.5, 1)) - _C.bell(_C.seg(t, 0, 0.5));
    return StatePose(angle: 0.17 * side, dx: 0.022 * side);
  }

  /// Kalit: qulfga biroz kiradi, o'z o'qida ~70° buriladi va qaytadi.
  static StatePose _turn(double t) {
    final push = _C.bell(t);
    final roll = _C.ease(_C.seg(t, 0.12, 0.45)) - _C.ease(_C.seg(t, 0.58, 0.9));
    return StatePose(tiltX: 1.2 * roll, dx: 0.025 * push, dy: 0.025 * push);
  }

  static StatePose _tick(double t) {
    final a = _C.snap(_C.seg(t, 0.04, 0.42));
    final b = _C.snap(_C.seg(t, 0.5, 0.88));
    final s = 1 + 0.03 * (a + b);
    return StatePose(angle: 0.14 * (a - b), scaleX: s, scaleY: s);
  }

  /// Taqvim: varaq yuqori chetidan orqaga ochilib (pastki cheti uzoqlashadi —
  /// kichrayadi, "baliq ko'zi"dek kengaymaydi), joyiga tushib biroz eziladi.
  static StatePose _calendar(double t) {
    final open = _C.bell(_C.seg(t, 0.04, 0.6));
    final settle = _C.bell(_C.seg(t, 0.56, 0.86));
    return StatePose(tiltX: 0.7 * open, scaleX: 1 + 0.03 * settle, scaleY: 1 - 0.05 * settle);
  }

  /// Sakrash: o'tirib olish → havoda cho'zilish → qo'nishda ezilish → joyiga.
  static StatePose _hop(double t) {
    final crouch = _C.bell(_C.seg(t, 0, 0.16));
    final u = _C.seg(t, 0.12, 0.62);
    final air = _C.arch(u);
    final stretch = math.sin(math.pi * u) * (1 - u);
    final land = _C.bell(_C.seg(t, 0.6, 0.78));
    final rebound = _C.bell(_C.seg(t, 0.76, 0.98));
    return StatePose(
      dy: -0.13 * air,
      scaleX: 1 + 0.07 * crouch - 0.05 * stretch + 0.09 * land - 0.02 * rebound,
      scaleY: 1 - 0.09 * crouch + 0.08 * stretch - 0.12 * land + 0.03 * rebound,
      lift: air,
    );
  }

  static StatePose _send(double t) {
    final k = _C.ease(_C.seg(t, 0, 0.4)) - _C.ease(_C.seg(t, 0.45, 1));
    final s = 1 - 0.06 * k;
    return StatePose(
      dx: 0.07 * k,
      dy: -0.07 * k,
      angle: -0.1 * _C.bell(_C.seg(t, 0, 0.6)),
      scaleX: s,
      scaleY: s,
      lift: k,
    );
  }

  static StatePose _alarm(double t) {
    final s = 1 + 0.1 * _C.bell(_C.seg(t, 0, 0.32)) + 0.08 * _C.bell(_C.seg(t, 0.36, 0.7));
    return StatePose(angle: 0.05 * _C.osc(t, 6) * _C.bell(_C.seg(t, 0, 0.72)), scaleX: s, scaleY: s);
  }
}
