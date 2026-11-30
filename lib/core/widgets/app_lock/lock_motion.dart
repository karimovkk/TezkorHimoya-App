import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// "Harakatni kamaytirish" (Android `disableAnimations` yoki iOS `reduceMotion`):
/// qulf animatsiyalari darhol, silkinish va to'lqinsiz.
bool lockReduceMotion(BuildContext context) =>
    MediaQuery.disableAnimationsOf(context) || MediaQuery.reduceMotionOf(context);

/// Animatsiya davomiyligi ("harakatni kamaytirish"da 0).
Duration lockDur(BuildContext context, Duration d) => lockReduceMotion(context) ? Duration.zero : d;

/// Qulf animatsiyalari sobitlari (M1–M18, `docs/DIZAYN_TIZIMI.md`).
abstract final class LockMotion {
  // M1 — tugma bosilishi.
  static const keyIn = Duration(milliseconds: 70);
  static const keyOut = Duration(milliseconds: 180);

  // M2/M3 — nuqta to'lishi va bo'shashi.
  static const dotFill = Duration(milliseconds: 180);
  static const dotClear = Duration(milliseconds: 120);

  // M4 — o'chirish tugmasi paydo bo'lishi.
  static const backspace = Duration(milliseconds: 140);

  // M5 — tekshiruv to'lqini: faqat haqiqatan sekin tekshiruvda (odatiy
  // ~250 ms li xesh tugaguncha boshlanmaydi — chala "titrash" ko'rinmasin);
  // to'xtaganda nuqtalar 120 ms da silliq joyiga qaytadi.
  static const waveDelay = Duration(milliseconds: 350);
  static const wave = Duration(milliseconds: 720);
  static const waveSettle = Duration(milliseconds: 120);

  // M6/M7 — noto'g'ri kod: silkinish, keyin asl holat.
  static const shake = Duration(milliseconds: 460);
  static const resetHold = Duration(milliseconds: 180);
  static const reset = Duration(milliseconds: 200);

  // M8 — xabar qatori.
  static const messageIn = Duration(milliseconds: 200);
  static const messageOut = Duration(milliseconds: 160);

  // M9 — kutish rejimi.
  static const cooldown = Duration(milliseconds: 260);

  // M10 — sovuq ochilish (kirish animatsiyasidan qulfga).
  static const revealCircle = Duration(milliseconds: 560);
  static const revealGlideDelay = Duration(milliseconds: 180);
  static const revealGlide = Duration(milliseconds: 520);
  static const revealContentDelay = Duration(milliseconds: 420);
  static const revealTotal = Duration(milliseconds: 1100);

  // M11 — fondan qaytish.
  static const resumeGlide = Duration(milliseconds: 300);
  static const resumeTotal = Duration(milliseconds: 620);

  /// iOS: native parda (~2 kadr + 80 ms so'nish) olinguncha M11 kutadi.
  static const nativeRevealHold = Duration(milliseconds: 180);

  // M12 — qulf ochilishi.
  static const unlock = Duration(milliseconds: 540);

  // M13 — parda.
  static const coverOut = Duration(milliseconds: 200);

  // M14 — qadam almashishi.
  static const step = Duration(milliseconds: 560);

  // M15 — "Tayyor".
  static const done = Duration(milliseconds: 520);

  // M16 — klaviatura ⇄ "unutdingizmi".
  static const forgotOut = Duration(milliseconds: 220);
  static const forgotIn = Duration(milliseconds: 300);

  // M17 — sozlama qatorlari.
  static const rowsIn = Duration(milliseconds: 280);
  static const rowsOut = Duration(milliseconds: 220);

  // M18 — panel so'nishi (chiqish, xabar).
  static const fadeOut = Duration(milliseconds: 300);

  /// Panel almashishi (xato ⇄ qulf ⇄ chiqish).
  static const swap = Duration(milliseconds: 220);

  /// Silkinish (M6): siljish nuqtalari va bo'laklar ulushi.
  static const _shakeDx = [0.0, -12.0, 11.0, -8.0, 5.0, -2.0, 0.0];
  static const _shakeWeights = [0.14, 0.18, 0.18, 0.17, 0.16, 0.17];

  /// [t] (0..1) bo'yicha gorizontal siljish.
  static double shakeOffset(double t) {
    if (t <= 0 || t >= 1) return 0;
    var start = 0.0;
    for (var i = 0; i < _shakeWeights.length; i++) {
      final end = start + _shakeWeights[i];
      if (t <= end || i == _shakeWeights.length - 1) {
        final local = ((t - start) / _shakeWeights[i]).clamp(0.0, 1.0);
        final eased = Curves.easeInOut.transform(local);
        return _shakeDx[i] + (_shakeDx[i + 1] - _shakeDx[i]) * eased;
      }
      start = end;
    }
    return 0;
  }

  /// To'lqin (M5): [i]-nuqta masshtabi, [t] — tsikl ulushi (0..1).
  static double waveScale(double t, int i) {
    const dotLag = 90 / 720;
    final local = (t - i * dotLag) % 1.0;
    // 1 → 0,72 → 1 (sinus yarim to'lqin, tsiklning birinchi yarmida).
    if (local > 0.5) return 1;
    return 1 - 0.28 * math.sin(math.pi * local / 0.5);
  }
}
