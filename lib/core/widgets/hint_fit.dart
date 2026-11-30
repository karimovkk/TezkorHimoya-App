import 'package:material_ui/material_ui.dart';

/// Bir qatorli yo'riqnoma (placeholder) tanlovi — bosh sahifadagi AI maydoni
/// va AI sahifasidagi savol maydoni uchun (2026-11-18, foydalanuvchi: web'dagi
/// "Vaziyatingizni oddiy so'zlar bilan yozing — Tezkor Himoya tushunadi, …"
/// matnini "qisqaroq qilib, maydonga maksimal sig'dirish").
///
/// Variantlar uzunidan qisqasiga beriladi (ARB'da har biri alohida qatorda).
/// Maydonga bir qatorda **to'liq** sig'adigan eng uzuni olinadi: avval
/// odatiy shriftda, sig'masa [minSize] gacha kichraytirib (harflar orasi ham
/// zichroq). Kesilgan "…" bo'lmasin — hech biri sig'masa (juda katta matn) —
/// eng qisqasi kichik shriftda.
class HintFit {
  const HintFit._(this.text, this.style);

  /// Ko'rsatiladigan matn.
  final String text;

  /// Kichraytirilgan uslub; null — maydonning odatiy uslubi sig'di.
  final TextStyle? style;

  /// Uzun matn sig'ishi uchun shrift kichrayishi mumkin bo'lgan eng kichik o'lcham (pt).
  static const minSize = 14.0;

  /// ARB matnidagi variantlar (har qator — bitta variant; bo'sh qatorlarsiz).
  static List<String> variants(String raw) => [
    for (final line in raw.split('\n'))
      if (line.trim().isNotEmpty) line.trim(),
  ];

  /// [variants] dan [width] kenglikka [style] bilan bir qatorda sig'adigan eng
  /// uzunini tanlaydi (haqiqiy shrift va tizimdagi matn kattaligi bilan).
  static HintFit of(
    BuildContext context, {
    required List<String> variants,
    required double width,
    required TextStyle? style,
  }) {
    if (variants.isEmpty) return const HintFit._('', null);
    // Kichik variant: 14 pt va zichroq harf oralig'i (bodyLarge'ning 0,5 pt
    // oralig'i uzun matnda ~20 pt qo'shadi).
    final small = style?.copyWith(fontSize: minSize, letterSpacing: 0.1);
    final direction = Directionality.of(context);
    final scaler = MediaQuery.textScalerOf(context);
    bool fits(String text, TextStyle? s) {
      if (width <= 0) return false;
      final painter = TextPainter(
        text: TextSpan(text: text, style: s),
        textDirection: direction,
        textScaler: scaler,
        maxLines: 1,
      )..layout(maxWidth: width);
      final ok = !painter.didExceedMaxLines && painter.width <= width;
      painter.dispose();
      return ok;
    }

    for (final v in variants) {
      if (fits(v, style)) return HintFit._(v, null);
      if (fits(v, small)) return HintFit._(v, small);
    }
    return HintFit._(variants.last, small);
  }
}
