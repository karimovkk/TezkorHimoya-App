import 'package:material_ui/material_ui.dart';

/// `InfoCapsule` boshida matndan tashqari joy: chegara (2), ichki joy (24),
/// belgi (36 + 10) va "⌄" (8 + 20).
const _capsuleChrome = 100.0;

/// Bo'laklar orasidagi ajratgich ("Audio qo'ng'iroq · 30 daqiqa").
const urgentSummarySeparator = ' · ';

/// Yopiq kapsula ostidagi qiymat ("30 daqiqa · yozma") [width] enli
/// kapsulada (xizmat sahifasi va so'rov sahifasi): bir qatorga sig'masa (tor
/// ekran, katta matn) — bo'laklar ustma-ust, "·" siz (qator oxirida yoki
/// boshida yolg'iz "·" qolmaydi). [emphasize] — `InfoCapsule.emphasize` bilan
/// bir xil uslub.
String urgentCapsuleSummary(BuildContext context, String summary, double width, {bool emphasize = false}) {
  final parts = summary.split(urgentSummarySeparator);
  if (parts.length < 2 || !width.isFinite) return summary;
  final theme = Theme.of(context);
  final style = emphasize
      ? theme.textTheme.titleSmall!.copyWith(fontWeight: FontWeight.w700)
      : theme.textTheme.bodyMedium!.copyWith(fontWeight: FontWeight.w500);
  final painter = TextPainter(
    text: TextSpan(text: summary, style: style),
    textDirection: Directionality.of(context),
    textScaler: MediaQuery.textScalerOf(context),
    maxLines: 1,
  )..layout();
  final fits = painter.width <= width - _capsuleChrome;
  painter.dispose();
  return fits ? summary : parts.join('\n');
}

/// Qiymat bo'linmasin ("30 daqiqa", "20.11.2026, 16:57"):
/// oddiy bo'shliqlar bo'linmas bo'shliqqa almashadi.
String urgentKeep(String s) => s.replaceAll(' ', ' ');
