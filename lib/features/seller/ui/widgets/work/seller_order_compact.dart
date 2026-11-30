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

/// Yakunlangan buyurtma — ixcham karta (mijozdagi "Yakunlangan" qatori
/// tilida): chapda holat doirasi (natija — to'q, bekor qilingan — kulrang
/// "×"), xizmat nomi, raqam, holat va sana; baholangan bo'lsa —
/// yulduz va baho. Bosilsa — buyurtma sahifasi.
class SellerOrderCompact extends StatelessWidget {
  const SellerOrderCompact({super.key, required this.c, required this.onTap});

  final SellerOrderCase c;
  final VoidCallback onTap;

  static const _node = 38.0;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final o = c.order;
    final cancelled = c.kind == SellerOrderKind.cancelled;
    final state = switch (c.kind) {
      SellerOrderKind.rated => l.sellerWorkPhaseRated,
      SellerOrderKind.cancelled => l.sellerWorkPhaseCancelled,
      _ => l.sellerOrdersDeliveredTitle,
    };
    // Sana o'z ma'nosida: yakunlangan — yakunlangan kun; bekor qilingan — buyurtma kuni (aniq yozilgan).
    final date = cancelled
        ? (o.createdAt == null ? '' : l.sellerOrdersCreatedAt(formatDate(o.createdAt)))
        : formatDate(o.completedAt);
    final stateStyle = theme.textTheme.bodySmall?.copyWith(
      color: cancelled ? cs.onSurfaceVariant : cs.onSurface,
      fontWeight: FontWeight.w600,
    );
    final muted = theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant, fontWeight: FontWeight.w600);
    final stars = o.ratingValue;
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(12, 14, 16, 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CaseStepNode(
            index: CaseStepTrack.steps - 1,
            size: _node,
            closed: cancelled,
            state: CaseNodeState.passed,
            image: SellerOrderCase.trackImages.last,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  LineFitText(
                    o.title.isNotEmpty ? serverText(context, o.title) : l.sellerWorkOrderTitle,
                    style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 4),
                  if (o.workId.isNotEmpty) ...[
                    // Raqam bo'linmaydi: juda tor joyda biroz kichrayadi.
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerStart,
                      child: Text('#${o.workId}', style: muted, maxLines: 1, softWrap: false),
                    ),
                    const SizedBox(height: 4),
                  ],
                  Wrap(
                    spacing: 6,
                    runSpacing: 2,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (c.kind == SellerOrderKind.rated && stars > 0)
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(AppIcons.starFill, size: 15, color: AppColors.rating(cs)),
                            const SizedBox(width: 3),
                            Text(stars.toStringAsFixed(stars % 1 == 0 ? 0 : 1), style: stateStyle),
                          ],
                        ),
                      Text(date.isEmpty ? state : '$state · $date', style: stateStyle),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
