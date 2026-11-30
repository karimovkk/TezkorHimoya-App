import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_badge.dart';
import 'package:tezkor_himoya_app/core/widgets/status_chip.dart';

/// "Tasdiqlangan" belgisi (`verification_badge.label`, bo'lmasa standart matn).
/// Bosilganda belgining ma'nosi pastdan chiqadigan oynada tushuntiriladi.
class VerifiedBadge extends StatelessWidget {
  const VerifiedBadge({super.key, this.label = ''});

  final String label;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = label.isNotEmpty ? serverText(context, label) : l.commonVerified;
    return Semantics(
      button: true,
      label: text,
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: () => _explain(context, l),
        child: StatusChip(label: text, tone: AppTone.info, icon: AppIcons.sealCheckFill),
      ),
    );
  }

  Future<void> _explain(BuildContext context, AppLocalizations l) => showModalBottomSheet<void>(
    context: context,
    useSafeArea: true,
    builder: (ctx) {
      final theme = Theme.of(ctx);
      return Padding(
        padding: EdgeInsets.fromLTRB(24, 4, 24, 16 + MediaQuery.paddingOf(ctx).bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const IconBadge(icon: AppIcons.duoSealCheck, size: 76),
            const SizedBox(height: 16),
            Text(
              l.lawyersVerifiedTitle,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Text(
              l.lawyersVerifiedDescription,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 22),
            SizedBox(
              width: double.infinity,
              child: FilledButton(onPressed: () => Navigator.of(ctx).pop(), child: Text(l.commonOk)),
            ),
          ],
        ),
      );
    },
  );
}
