import 'dart:ui' show lerpDouble;

import 'package:material_ui/material_ui.dart';

/// Ko'k panel ustidagi oq TH qalqoni (ikki ohangli): butun belgi oq
/// [seal] ga qarab 60 → 100 %, logoning oq qismlari (qalqon tepasi va "T")
/// doim 100 %. Qulf ochilganda [seal] 0 → 1 — qalqon "muhrlanadi" (M12).
///
/// Manba — qorong'i tema belgisi (`mark_dark.png`: tepa va "T" oq, qolgani ko'k).
class LockMark extends StatelessWidget {
  const LockMark({super.key, required this.height, this.seal = 0});

  /// Belgi nisbati (eni/bo'yi).
  static const aspect = 460 / 512;

  static const asset = 'assets/images/logo/mark_dark.png';

  final double height;
  final double seal;

  /// Faqat oq piksellarni qoldiruvchi filtr: alfa = R + A − 255 (oq — 100 %,
  /// ko'k — 0 %), rang — oq.
  static const _whiteOnly = ColorFilter.matrix([
    0, 0, 0, 0, 255, //
    0, 0, 0, 0, 255, //
    0, 0, 0, 0, 255, //
    1, 0, 0, 1, -255, //
  ]);

  @override
  Widget build(BuildContext context) {
    final white = Theme.of(context).colorScheme.onPrimary;
    final width = height * aspect;
    final image = Image.asset(
      asset,
      width: width,
      height: height,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
      excludeFromSemantics: true,
      gaplessPlayback: true,
    );
    return ExcludeSemantics(
      child: SizedBox(
        width: width,
        height: height,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Opacity(
              opacity: lerpDouble(0.60, 1.0, seal.clamp(0.0, 1.0))!,
              child: Image.asset(
                asset,
                width: width,
                height: height,
                fit: BoxFit.contain,
                color: white,
                colorBlendMode: BlendMode.srcIn,
                filterQuality: FilterQuality.medium,
                excludeFromSemantics: true,
                gaplessPlayback: true,
              ),
            ),
            ColorFiltered(colorFilter: _whiteOnly, child: image),
          ],
        ),
      ),
    );
  }
}
