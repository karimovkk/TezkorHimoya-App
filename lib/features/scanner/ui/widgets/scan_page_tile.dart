import 'package:flutter/semantics.dart' show CustomSemanticsAction;
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/doc_viewer/doc_viewer.dart' show DocPalette;
import 'package:tezkor_himoya_app/core/widgets/skeleton.dart';
import 'package:tezkor_himoya_app/features/scanner/logic/scan_review_state.dart';
import 'package:tezkor_himoya_app/features/scanner/ui/widgets/scan_page_image.dart';

/// To'rdagi bitta sahifa: oq karta, ichida kulrang "stol"da sahifa rasmi
/// (A4 joy, nisbati saqlangan, burilishi bilan), ostida raqami va 48 pt "⋮".
/// Surilayotganda biroz kattalashadi va soyasi chuqurlashadi.
class ScanPageTile extends StatelessWidget {
  const ScanPageTile({
    super.key,
    required this.page,
    required this.number,
    required this.onTap,
    required this.onMenu,
    required this.onLongPressStart,
    required this.onLongPressMoveUpdate,
    required this.onLongPressEnd,
    required this.onLongPressCancel,
    required this.moveEarlierLabel,
    required this.moveLaterLabel,
    this.onMoveEarlier,
    this.onMoveLater,
    this.lifted = false,
  }) : _skeleton = false,
       semanticsLabel = '';

  /// Yozilayotgan varaq o'rnida (skelet).
  const ScanPageTile.skeleton({super.key, required this.semanticsLabel})
    : page = null,
      number = 0,
      onTap = null,
      onMenu = null,
      onLongPressStart = null,
      onLongPressMoveUpdate = null,
      onLongPressEnd = null,
      onLongPressCancel = null,
      onMoveEarlier = null,
      onMoveLater = null,
      moveEarlierLabel = '',
      moveLaterLabel = '',
      lifted = false,
      _skeleton = true;

  final ReviewPage? page;
  final int number;
  final VoidCallback? onTap;
  final VoidCallback? onMenu;
  final GestureLongPressStartCallback? onLongPressStart;
  final GestureLongPressMoveUpdateCallback? onLongPressMoveUpdate;
  final GestureLongPressEndCallback? onLongPressEnd;
  final VoidCallback? onLongPressCancel;
  final VoidCallback? onMoveEarlier;
  final VoidCallback? onMoveLater;
  final String moveEarlierLabel;
  final String moveLaterLabel;
  final bool lifted;
  final bool _skeleton;

  /// Skeletning ekran o'quvchi yozuvi ("Sahifalar tayyorlanmoqda").
  final String semanticsLabel;

  /// Pastki qator (raqam va "⋮") balandligi.
  static const footer = 48.0;

  /// Katak balandligi: rasm joyi A4 nisbatida (eni − ichki chet) + pastki qator.
  static double heightFor(BuildContext context, double width) => (width - 12) * 297 / 210 + 12 + footer;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final radius = BorderRadius.circular(16);
    final reduce = reduceMotionOf(context);
    final desk = DocPalette.desk(cs);
    final p = page;

    final Widget art = _skeleton || p == null
        ? const Skeleton(height: double.infinity, radius: 6)
        : Stack(
            fit: StackFit.expand,
            children: [
              ScanPageImage(page: p.image, turns: p.turns),
              // Tahrir (filtr, kesish) fonda tayyorlanmoqda — burchakda kichik aylana.
              PositionedDirectional(
                end: 0,
                bottom: 0,
                child: AnimatedOpacity(
                  opacity: p.pending ? 1 : 0,
                  duration: reduce ? Duration.zero : const Duration(milliseconds: 200),
                  child: p.pending ? const _Working() : const SizedBox.square(dimension: 26),
                ),
              ),
            ],
          );

    final Widget foot = _skeleton
        ? const Padding(padding: EdgeInsets.fromLTRB(10, 16, 10, 16), child: Skeleton(width: 28, height: 14))
        : Row(
            children: [
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  '$number',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              IconButton(
                tooltip: AppLocalizations.of(context).scannerPageActions,
                onPressed: onMenu,
                icon: Icon(AppIcons.moreVertical, size: 22, color: cs.onSurfaceVariant),
              ),
            ],
          );

    final card = AnimatedScale(
      scale: lifted ? 1.05 : 1,
      duration: reduce ? Duration.zero : const Duration(milliseconds: 160),
      curve: Curves.easeOutCubic,
      child: AnimatedContainer(
        duration: reduce ? Duration.zero : const Duration(milliseconds: 160),
        decoration: BoxDecoration(
          color: dark ? cs.surfaceContainerLow : cs.surface,
          borderRadius: radius,
          border: dark ? Border.all(color: cs.outlineVariant) : null,
          boxShadow: dark
              ? null
              : [
                  BoxShadow(
                    color: cs.shadow.withValues(alpha: lifted ? 0.16 : 0.05),
                    blurRadius: lifted ? 26 : 16,
                    offset: Offset(0, lifted ? 12 : 5),
                  ),
                  BoxShadow(color: cs.shadow.withValues(alpha: 0.03), blurRadius: 3, offset: const Offset(0, 1)),
                ],
        ),
        child: ClipRRect(
          borderRadius: radius,
          child: Column(
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(6, 6, 6, 0),
                  child: DecoratedBox(
                    decoration: BoxDecoration(color: desk, borderRadius: BorderRadius.circular(11)),
                    child: Padding(padding: const EdgeInsets.all(8), child: art),
                  ),
                ),
              ),
              SizedBox(height: footer, child: foot),
            ],
          ),
        ),
      ),
    );

    if (_skeleton) {
      return Semantics(
        label: semanticsLabel,
        child: ExcludeSemantics(child: card),
      );
    }
    final l = AppLocalizations.of(context);
    return Semantics(
      label: l.scannerPageTitle(number),
      button: true,
      customSemanticsActions: {
        CustomSemanticsAction(label: moveEarlierLabel): ?onMoveEarlier,
        CustomSemanticsAction(label: moveLaterLabel): ?onMoveLater,
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        onLongPressStart: onLongPressStart,
        onLongPressMoveUpdate: onLongPressMoveUpdate,
        onLongPressEnd: onLongPressEnd,
        onLongPressCancel: onLongPressCancel,
        child: card,
      ),
    );
  }
}

/// "Tayyorlanmoqda" belgisi: oq doirada ko'k aylana.
class _Working extends StatelessWidget {
  const _Working();

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return ExcludeSemantics(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: cs.surface,
          shape: BoxShape.circle,
          boxShadow: [BoxShadow(color: cs.shadow.withValues(alpha: 0.12), blurRadius: 6, offset: const Offset(0, 2))],
        ),
        child: const Padding(
          padding: EdgeInsets.all(5),
          child: SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2)),
        ),
      ),
    );
  }
}
