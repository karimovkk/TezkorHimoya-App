import 'dart:math' as math;

/// Holat belgilari harakatlari uchun kichik egri chiziqlar (0..1 vaqt).
/// Hammasi sof funksiya: chekka qiymatlarda aniq 0 yoki 1 — harakat boshi va
/// oxiri tinch holatga sakrashsiz tushadi.
abstract final class StateCurves {
  /// [x] ni 0..1 oralig'iga qisadi.
  static double clamp01(double x) => x <= 0 ? 0 : (x >= 1 ? 1 : x);

  /// [t] ning [a]..[b] bo'lagidagi ulushi (0..1).
  static double seg(double t, double a, double b) => clamp01((t - a) / (b - a));

  /// 0 → 1 → 0, ikki chekkada ham tezlik nol (sin²).
  static double bell(double u) {
    final s = math.sin(math.pi * clamp01(u));
    return s * s;
  }

  /// 0 → 1 → 0, yarim sinus (sakrash, uchish yoyi).
  static double arch(double u) => math.sin(math.pi * clamp01(u));

  /// Yumshoq boshlanib, yumshoq tugaydi (0 → 1).
  static double ease(double u) => 0.5 - 0.5 * math.cos(math.pi * clamp01(u));

  /// Tez boshlanib, sekin tugaydi (0 → 1).
  static double easeOut(double u) {
    final x = 1 - clamp01(u);
    return 1 - x * x * x;
  }

  /// Oxirida biroz o'tib ketib, joyiga qaytadi (0 → 1, [k] — o'tib ketish kuchi).
  static double backOut(double u, [double k = 1.4]) {
    final x = clamp01(u) - 1;
    return 1 + (k + 1) * x * x * x + k * x * x;
  }

  /// [n] marta to'liq tebranish (sinus).
  static double osc(double t, double n) => math.sin(2 * math.pi * n * t);

  /// Tez chiqib, sekin qaytadigan "chiq-chiq" (soat taqillashi): 0 → 1 → 0.
  static double snap(double u) {
    if (u <= 0 || u >= 1) return 0;
    return u < 0.3 ? ease(u / 0.3) : 1 - ease((u - 0.3) / 0.7);
  }

  /// `(1 - t)^p` — so'nib boruvchi tebranish o'rovi.
  static double decay(double t, [double p = 2]) => math.pow(1 - clamp01(t), p).toDouble();
}
