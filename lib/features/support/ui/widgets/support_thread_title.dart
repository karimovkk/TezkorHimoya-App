import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';

import 'package:tezkor_himoya_app/features/support/logic/support_thread.dart';
import 'package:tezkor_himoya_app/features/support/ui/widgets/support_avatar.dart';
import 'package:tezkor_himoya_app/features/support/ui/widgets/support_labels.dart';

/// Suhbat ekrani sarlavhasi: kim bilan yozishilmoqda (operator, AI instruktor
/// yoki "Tezkor Himoya yordam") va uning holati.
class SupportThreadTitle extends StatelessWidget {
  const SupportThreadTitle({super.key, required this.thread});

  final SupportThread thread;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final t = thread.ticket;
    final operator = thread.operatorName;
    final ai = operator.isEmpty && t.isAiHandling;
    final name = operator.isNotEmpty ? operator : (ai ? l.supportRoleAi : l.supportTeamName);
    final String line;
    if (t.isClosed) {
      line = supportStatusLabel(l, t.status);
    } else if (operator.isNotEmpty) {
      line = l.supportRoleOperator;
    } else if (ai) {
      line = l.supportStatusAiHandling;
    } else if (t.isWaiting) {
      line = l.supportOperatorSoon;
    } else {
      line = l.supportReplyFast;
    }
    return Row(
      children: [
        SupportAvatar(name: operator, ai: ai, size: 38),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700, height: 1.2),
              ),
              const SizedBox(height: 1),
              Text(
                line,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
