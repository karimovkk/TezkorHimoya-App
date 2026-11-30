import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/case_step_track.dart';
import 'package:tezkor_himoya_app/core/widgets/line_fit_text.dart';

import 'package:tezkor_himoya_app/features/seller/logic/work/seller_order_case.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/seller_case_line.dart';

/// "Natijalarim" → Buyurtmalar: bitta buyurtma — Buyurtmalar tabidagi ixcham
/// karta tilida ([SellerOrderCompact] kabi): chapda advokat yo'lidagi hozirgi
/// qadam doirasi (yakunlangani — to'q, jarayondagisi — ko'k), xizmat nomi (2
/// qatorgacha, "…" yo'q), "#ISH", holat (ish kartasidagi holat
/// qatorining nomi — [sellerCaseLine]) va buyurtma sanasi; baholangan bo'lsa —
/// yulduz va baho. Bosilsa — buyurtma sahifasi ([onTap]).
class ResultsOrderTile extends StatelessWidget {
  const ResultsOrderTile({super.key, required this.c, required this.viewer, required this.onTap});

  final SellerOrderCase c;

  /// Joriy foydalanuvchi (holat qatorida navbat kimdaligi).
  final String viewer;
  final VoidCallback onTap;

  static const _node = 38.0;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final o = c.order;
    final cancelled = c.kind == SellerOrderKind.cancelled;
    final finished = c.kind == SellerOrderKind.delivered || c.kind == SellerOrderKind.rated;
    final index = (c.step == 0 ? CaseStepTrack.steps : c.step) - 1;
    final title = o.title.isNotEmpty ? serverText(context, o.title) : l.sellerWorkOrderTitle;
    final state = c.kind == SellerOrderKind.rated
        ? l.sellerWorkPhaseRated
        : sellerCaseLine(l, c, viewerId: viewer).title;
    final date = formatDate(o.createdAt);
    // Nuqta holatga yopishadi — tor joyda yolg'iz "·" qolmaydi.
    final line = date.isEmpty ? state : '$state · $date';
    final stars = o.ratingValue;
    final rated = c.kind == SellerOrderKind.rated && stars > 0;
    final starsText = rated ? stars.toStringAsFixed(stars % 1 == 0 ? 0 : 1) : '';
    final stateStyle = theme.textTheme.bodySmall?.copyWith(
      color: cancelled ? cs.onSurfaceVariant : cs.onSurface,
      fontWeight: FontWeight.w600,
    );
    final muted = theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant, fontWeight: FontWeight.w600);
    final id = o.workId.trim();
    return Semantics(
      button: true,
      label: [
        title,
        if (id.isNotEmpty) '${l.sellerOrdersCase} #$id',
        if (rated) '★ $starsText',
        line,
      ].join(', '),
      onTap: onTap,
      excludeSemantics: true,
      child: AppCard(
        onTap: onTap,
        padding: const EdgeInsetsDirectional.fromSTEB(12, 14, 16, 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CaseStepNode(
              index: index.clamp(0, CaseStepTrack.steps - 1),
              size: _node,
              closed: cancelled,
              state: finished || cancelled ? CaseNodeState.passed : CaseNodeState.current,
              image: SellerOrderCase.trackImages[index.clamp(0, CaseStepTrack.steps - 1)],
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    LineFitText(title, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 4),
                    // Raqam bo'linmaydi: juda tor joyda biroz kichrayadi.
                    if (id.isNotEmpty) ...[
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: AlignmentDirectional.centerStart,
                        child: Text(
                          '#$id',
                          style: muted?.copyWith(color: cs.primary, fontWeight: FontWeight.w700),
                          maxLines: 1,
                          softWrap: false,
                        ),
                      ),
                      const SizedBox(height: 4),
                    ],
                    Wrap(
                      spacing: 6,
                      runSpacing: 2,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (rated)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(AppIcons.starFill, size: 15, color: AppColors.rating(cs)),
                              const SizedBox(width: 3),
                              Text(starsText, style: stateStyle),
                            ],
                          ),
                        Text(line, style: stateStyle),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
