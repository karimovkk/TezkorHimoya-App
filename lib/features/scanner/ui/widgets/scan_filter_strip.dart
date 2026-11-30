import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/doc_requests/doc_scanner.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_viewer.dart' show DocPalette;
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/press_scale.dart';
import 'package:tezkor_himoya_app/features/scanner/data/scan_filter.dart';
import 'package:tezkor_himoya_app/features/scanner/ui/widgets/scan_page_image.dart';
import 'package:tezkor_himoya_app/features/scanner/ui/widgets/scan_raw_image.dart';

/// Filtrlar paneli (CamScanner'dagidek, 2026-11-24): tepada "Filtr" va
/// «Hammasiga», ostida 5 ta karta — har biri shu sahifaning o'zi shu filtr
/// bilan (jonli eskiz), nomi; tanlangani ko'k chegara va "✓". Eskiz hali
/// tayyor bo'lmasa — sahifa rasmi rang matritsasi bilan (taxminiy), keyin
/// aniq eskiz silliq almashadi. Kartalar bir qatorda: sig'masa qator
/// suriladi (o'ng cheti so'nadi). Matn ×1,6 dan oshmaydi.
class ScanFilterStrip extends StatelessWidget {
  const ScanFilterStrip({
    super.key,
    required this.value,
    required this.page,
    required this.thumbOf,
    required this.onChanged,
    this.onApplyAll,
    this.showApplyAll = true,
  });

  final ScanFilter value;

  /// Eskiz tayyor bo'lguncha ko'rsatiladigan sahifa rasmi.
  final DocScanPage page;
  final ui.Image? Function(ScanFilter filter) thumbOf;
  final ValueChanged<ScanFilter> onChanged;

  /// «Hammasiga» (null — nofaol: hamma sahifada shu filtr).
  final VoidCallback? onApplyAll;

  /// Bitta sahifali skanda «Hammasiga» yo'q.
  final bool showApplyAll;

  static const _gap = 10.0;
  static const _pad = 16.0;

  /// Nomlar uchun umumiy shrift koeffitsienti: eng uzuni ham karta eniga bir
  /// qatorda sig'adi (hamma nom bir xil o'lchamda — biri kichik, biri katta bo'lmasin).
  static double _labelScale(BuildContext context, List<String> labels, double width) {
    final style = _labelStyle(Theme.of(context), selected: true);
    final painter = TextPainter(
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    );
    var k = 1.0;
    for (final s in labels) {
      painter
        ..text = TextSpan(text: s, style: style)
        ..layout();
      if (painter.width > width) k = math.min(k, width / painter.width);
    }
    painter.dispose();
    return math.max(0.55, k * 0.98);
  }

  static TextStyle _labelStyle(ThemeData theme, {required bool selected}) =>
      theme.textTheme.labelMedium!.copyWith(fontWeight: selected ? FontWeight.w700 : FontWeight.w600);

  static String labelOf(AppLocalizations l, ScanFilter f) => switch (f) {
    ScanFilter.original => l.scannerFilterOriginal,
    ScanFilter.auto => l.scannerFilterAuto,
    ScanFilter.bright => l.scannerFilterBright,
    ScanFilter.gray => l.scannerFilterGray,
    ScanFilter.bw => l.scannerFilterBw,
  };

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.6,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(_pad, 4, 8, 0),
            child: Row(
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      l.scannerToolFilter,
                      style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
                if (showApplyAll)
                  TextButton.icon(
                    onPressed: onApplyAll,
                    style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                    icon: Icon(AppIcons.layers, size: 20, color: onApplyAll == null ? null : cs.primary),
                    label: Text(l.scannerFilterAll),
                  ),
              ],
            ),
          ),
          LayoutBuilder(
            builder: (context, c) {
              const n = 5;
              final avail = c.maxWidth - _pad * 2;
              final fit = (avail - _gap * (n - 1)) / n;
              final fits = fit >= 58;
              final width = fits ? math.min(fit, 80.0) : 62.0;
              final labelScale = _labelScale(context, [for (final f in ScanFilter.values) labelOf(l, f)], width);
              final cards = [
                for (final f in ScanFilter.values)
                  _FilterCard(
                    key: ValueKey(f),
                    label: labelOf(l, f),
                    labelScale: labelScale,
                    filter: f,
                    page: page,
                    thumb: thumbOf(f),
                    selected: f == value,
                    width: width,
                    onTap: () => onChanged(f),
                  ),
              ];
              if (fits) {
                return Padding(
                  padding: const EdgeInsets.fromLTRB(_pad, 4, _pad, 8),
                  child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: cards),
                );
              }
              // Sig'maydi: qator suriladi, o'ng cheti so'nadi (keyingi kartalar borligi ko'rinsin).
              return ShaderMask(
                blendMode: BlendMode.dstIn,
                shaderCallback: (r) => LinearGradient(
                  colors: [Colors.white, Colors.white, Colors.white.withValues(alpha: 0)],
                  stops: const [0, 0.86, 1],
                ).createShader(r),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(_pad, 4, _pad + 24, 8),
                  child: Row(
                    children: [
                      for (var i = 0; i < cards.length; i++) ...[if (i > 0) const SizedBox(width: _gap), cards[i]],
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _FilterCard extends StatelessWidget {
  const _FilterCard({
    super.key,
    required this.label,
    required this.labelScale,
    required this.filter,
    required this.page,
    required this.thumb,
    required this.selected,
    required this.width,
    required this.onTap,
  });

  final String label;

  /// Hamma kartada bir xil shrift koeffitsienti ([ScanFilterStrip._labelScale]).
  final double labelScale;
  final ScanFilter filter;
  final DocScanPage page;
  final ui.Image? thumb;
  final bool selected;
  final double width;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final reduce = reduceMotionOf(context);
    final motion = reduce ? Duration.zero : const Duration(milliseconds: 220);
    final height = width * 4 / 3;
    final t = thumb;
    final Widget picture = t != null
        ? ScanRawImage(key: ValueKey(t), image: t, alignment: Alignment.topCenter)
        : _Approx(key: ValueKey('approx-${page.path}'), page: page, filter: filter);
    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      label: label,
      excludeSemantics: true,
      child: PressScale(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: SizedBox(
            width: width,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedContainer(
                  duration: motion,
                  curve: Curves.easeOutCubic,
                  width: width,
                  height: height,
                  padding: const EdgeInsets.all(2.5),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(color: selected ? cs.primary : cs.outlineVariant, width: selected ? 2.5 : 1),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        AnimatedSwitcher(
                          duration: motion,
                          layoutBuilder: (current, previous) =>
                              Stack(fit: StackFit.expand, children: [...previous, ?current]),
                          child: picture,
                        ),
                        PositionedDirectional(
                          top: 4,
                          end: 4,
                          child: AnimatedScale(
                            scale: selected ? 1 : 0,
                            duration: motion,
                            curve: Curves.easeOutBack,
                            child: DecoratedBox(
                              decoration: BoxDecoration(color: cs.primary, shape: BoxShape.circle),
                              child: Padding(
                                padding: const EdgeInsets.all(2),
                                child: Icon(AppIcons.check, size: 13, color: cs.onPrimary),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  softWrap: false,
                  style: FitText.scaled(
                    ScanFilterStrip._labelStyle(theme, selected: selected),
                    labelScale,
                  ).copyWith(color: selected ? cs.primary : cs.onSurfaceVariant),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Aniq eskiz tayyor bo'lguncha: sahifa rasmi filtrga yaqin rang matritsasi bilan.
class _Approx extends StatelessWidget {
  const _Approx({super.key, required this.page, required this.filter});

  final DocScanPage page;
  final ScanFilter filter;

  /// [s] — to'yinganlik, [c] — kontrast, [b] — yorug'lik qo'shimchasi (0…255), [pivot] — kontrast markazi.
  static List<double> _matrix(double s, double c, double b, {double pivot = 128}) {
    const lr = 0.299, lg = 0.587, lb = 0.114;
    final off = pivot * (1 - c) + b;
    List<double> row(double r, double g, double bl) => [r * c, g * c, bl * c, 0, off];
    return [
      ...row(lr * (1 - s) + s, lg * (1 - s), lb * (1 - s)),
      ...row(lr * (1 - s), lg * (1 - s) + s, lb * (1 - s)),
      ...row(lr * (1 - s), lg * (1 - s), lb * (1 - s) + s),
      0,
      0,
      0,
      1,
      0,
    ];
  }

  static List<double>? matrixOf(ScanFilter f) => switch (f) {
    ScanFilter.original => null,
    ScanFilter.auto => _matrix(1.1, 1.12, 8),
    ScanFilter.bright => _matrix(1.35, 1.35, 26),
    ScanFilter.gray => _matrix(0, 1.12, 4),
    ScanFilter.bw => _matrix(0, 3.2, 0, pivot: 150),
  };

  @override
  Widget build(BuildContext context) {
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final m = matrixOf(filter);
    final image = Image(
      image: ScanPageImage.providerOf(page, ScanPageImage.decodeSide(const Size(80, 107), dpr, page)),
      fit: BoxFit.cover,
      alignment: Alignment.topCenter,
      gaplessPlayback: true,
      errorBuilder: (_, _, _) => const ColoredBox(color: DocPalette.paper),
    );
    return m == null ? image : ColorFiltered(colorFilter: ColorFilter.matrix(m), child: image);
  }
}
