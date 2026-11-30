import 'package:flutter/foundation.dart' show immutable;

/// Holat belgisining bir lahzadagi holati ([StateMotion.pose] natijasi) —
/// faqat sonlar, Flutter vidjetlarisiz (sof hisob, testda tekshiriladi).
///
/// Siljish ([dx], [dy]) — belgi joyi o'lchamining ulushi; burilish va
/// kattalashish — harakat tayanch nuqtasi (`pivot`) atrofida.
@immutable
class StatePose {
  const StatePose({
    this.dx = 0,
    this.dy = 0,
    this.angle = 0,
    this.scaleX = 1,
    this.scaleY = 1,
    this.tiltX = 0,
    this.tiltY = 0,
    this.opacity = 1,
    this.lift = 0,
  });

  /// Tinch holat: harakat boshida va oxirida aynan shu (sakrash yo'q).
  static const rest = StatePose();

  /// Gorizontal siljish (joy o'lchamiga nisbatan).
  final double dx;

  /// Vertikal siljish (manfiy — yuqoriga).
  final double dy;

  /// Tekislikdagi burilish, radian (musbat — soat yo'nalishida).
  final double angle;

  final double scaleX;
  final double scaleY;

  /// Belgining asosiy o'qi atrofida 3D burilish (standart — gorizontal o'q:
  /// taqvim varag'i, kalit o'z o'qida), radian.
  final double tiltX;

  /// Vertikal o'q atrofida 3D burilish (karta qiyshayishi), radian.
  final double tiltY;

  /// Belgi shaffofligi (internet yo'q — "signal izlaydi").
  final double opacity;

  /// Belgi qanchalik ko'tarilgan (0..1) — ostidagi soya kichrayadi.
  final double lift;

  /// Chizishga moslangan holat: siljish va burilish [amp] marta (kichik
  /// joyda ham harakat sezilsin), burilish belgining [spin] ulushida
  /// (`StateGlyph.spin`). [keepAngle] — burilish o'zgarmaydi (180° ag'darilish).
  StatePose adjusted({double amp = 1, double spin = 1, bool keepAngle = false}) {
    if (amp == 1 && spin == 1) return this;
    return StatePose(
      dx: dx * amp,
      dy: dy * amp,
      angle: keepAngle ? angle : angle * amp * spin,
      scaleX: scaleX,
      scaleY: scaleY,
      tiltX: tiltX,
      tiltY: tiltY,
      opacity: opacity,
      lift: lift,
    );
  }

  /// Hamma qiymat chekli (NaN/∞ yo'q).
  bool get isFinite => [dx, dy, angle, scaleX, scaleY, tiltX, tiltY, opacity, lift].every((v) => v.isFinite);

  /// [other] bilan [eps] aniqlikda bir xil.
  bool closeTo(StatePose other, [double eps = 1e-6]) {
    final a = [dx, dy, angle, scaleX, scaleY, tiltX, tiltY, opacity, lift];
    final b = [
      other.dx,
      other.dy,
      other.angle,
      other.scaleX,
      other.scaleY,
      other.tiltX,
      other.tiltY,
      other.opacity,
      other.lift,
    ];
    for (var i = 0; i < a.length; i++) {
      if ((a[i] - b[i]).abs() > eps) return false;
    }
    return true;
  }

  @override
  bool operator ==(Object other) =>
      other is StatePose &&
      other.dx == dx &&
      other.dy == dy &&
      other.angle == angle &&
      other.scaleX == scaleX &&
      other.scaleY == scaleY &&
      other.tiltX == tiltX &&
      other.tiltY == tiltY &&
      other.opacity == opacity &&
      other.lift == lift;

  @override
  int get hashCode => Object.hash(dx, dy, angle, scaleX, scaleY, tiltX, tiltY, opacity, lift);

  @override
  String toString() =>
      'StatePose(dx: $dx, dy: $dy, angle: $angle, scale: $scaleX×$scaleY, tilt: $tiltX/$tiltY, '
      'opacity: $opacity, lift: $lift)';
}
