import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/case_step_track.dart';
import 'package:tezkor_himoya_app/core/widgets/hyphen_wrap_text.dart';

import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/case_kit.dart';

/// Yopilgan ish — ixcham karta (mijoz Buyurtmalaridagi tasdiqlangan ixcham
/// karta bilan bir oila): chapda holat doirasi (to'q, ichida [image] belgisi;
/// [closed] — kulrang "×"), nom ("…" yo'q), raqam, holat va sana.
class CaseCompactCard extends StatelessWidget {
  const CaseCompactCard({
    super.key,
    required this.title,
    required this.state,
    this.number = '',
    this.date = '',
    this.image,
    this.closed = false,
    this.onTap,
  });

  final String title;
  final String state;
  final String number;
  final String date;

  /// Doira ichidagi belgi (asset yo'li); null — "Natija" belgisi.
  final String? image;
  final bool closed;
  final VoidCallback? onTap;

  static const nodeSize = 38.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final muted = theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant, fontWeight: FontWeight.w600);
    final stateStyle = theme.textTheme.bodySmall?.copyWith(
      color: closed ? cs.onSurfaceVariant : cs.onSurface,
      fontWeight: FontWeight.w600,
    );
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(12, 14, 16, 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CaseStepNode(
            index: CaseStepTrack.steps - 1,
            size: nodeSize,
            closed: closed,
            state: CaseNodeState.passed,
            image: image,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  HyphenWrapText(title, style: theme.textTheme.titleSmall!.copyWith(fontWeight: FontWeight.w600)),
                  if (number.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    // Raqam bo'linmaydi: juda tor joyda biroz kichrayadi.
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerStart,
                      child: Text('#$number', style: muted, maxLines: 1, softWrap: false),
                    ),
                  ],
                  const SizedBox(height: 4),
                  Text(date.isEmpty ? state : '$state$workSep$date', style: stateStyle),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
