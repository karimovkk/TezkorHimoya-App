import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';

/// Qadamlar ko'rsatkichi (oqim sahifasining tepasida): [total] ta bo'lak.
///
/// [step] gacha bo'lgan bo'laklar ko'k. Oldinga o'tilganda yangi bo'lak
/// chapdan o'ngga to'ladi, orqaga qaytilganda o'ngdan chapga bo'shaydi.
/// Ikki qadamli oqimda (ro'yxatdan o'tish) bo'laklar uzunroq — 44 pt.
class StepProgress extends StatelessWidget {
  const StepProgress({super.key, required this.step, required this.total});

  /// 1 dan [total] gacha.
  final int step;
  final int total;

  static const _segment = 30.0;
  static const _wideSegment = 44.0;
  static const _gap = 6.0;
  static const _height = 5.0;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final reduce = MediaQuery.disableAnimationsOf(context);
    final segment = total <= 2 ? _wideSegment : _segment;
    return Semantics(
      label: AppLocalizations.of(context).authRegisterStep(step, total),
      excludeSemantics: true,
      child: SizedBox(
        width: total * segment + (total - 1) * _gap,
        height: _height,
        child: Row(
          children: [
            for (var i = 1; i <= total; i++) ...[
              if (i > 1) const SizedBox(width: _gap),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(_height / 2),
                  child: ColoredBox(
                    color: cs.outlineVariant,
                    child: TweenAnimationBuilder<double>(
                      // Birinchi chizishda 0 dan: ochilganda joriy bo'lak to'ladi.
                      tween: Tween(begin: reduce ? (i <= step ? 1 : 0) : 0, end: i <= step ? 1 : 0),
                      duration: reduce ? Duration.zero : const Duration(milliseconds: 460),
                      curve: Curves.easeOutCubic,
                      builder: (context, v, _) => Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: FractionallySizedBox(
                          widthFactor: v,
                          heightFactor: 1,
                          child: ColoredBox(color: cs.primary),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
