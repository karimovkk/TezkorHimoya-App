import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_tile.dart';
import 'package:tezkor_himoya_app/core/widgets/status_chip.dart';

import 'package:tezkor_himoya_app/features/profile/data/models/user_session.dart';

/// Bitta sessiya qatori (karta ichida): qurilma belgisi, nomi, IP va
/// oxirgi faollik, "Shu qurilma" belgisi (ko'k — ilova rangi; yashil emas)
/// va o'ngda "Chiqarish".
class SessionTile extends StatelessWidget {
  const SessionTile({super.key, required this.session, required this.busy, required this.onRevoke});

  final UserSession session;
  final bool busy;
  final VoidCallback? onRevoke;

  /// Qurilma turi nomidan (web `DeviceIcon`).
  static IconData iconFor(String label) {
    if (RegExp('ipad|tablet', caseSensitive: false).hasMatch(label)) return AppIcons.tablet;
    if (RegExp('iphone|android|ios|mobile|phone', caseSensitive: false).hasMatch(label)) {
      return AppIcons.smartphone;
    }
    return AppIcons.computer;
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final s = session;
    final current = s.current == true;
    final title = s.deviceLabel.isNotEmpty
        ? s.deviceLabel
        : s.ip.isNotEmpty
        ? s.ip
        : l.profileSessionDevice;
    final details = [s.ip, formatDateTime(s.lastUsedAt)].where((x) => x.isNotEmpty).join(' · ');
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconTile(icon: iconFor(s.deviceLabel), size: 42),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, maxLines: 2, overflow: TextOverflow.ellipsis, style: theme.textTheme.titleSmall),
                if (details.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(details, style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
                ],
                if (current) ...[
                  const SizedBox(height: 8),
                  StatusChip(label: l.profileSessionThisDevice, tone: AppTone.info, icon: AppIcons.check, wrap: true),
                ],
              ],
            ),
          ),
          const SizedBox(width: 4),
          if (busy)
            const Padding(
              padding: EdgeInsets.all(12),
              child: SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2)),
            )
          else
            FilledButton(
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 34),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                backgroundColor: cs.error.withValues(alpha: 0.08),
                foregroundColor: cs.error,
                textStyle: theme.textTheme.labelLarge,
                shape: const StadiumBorder(),
              ),
              onPressed: onRevoke,
              child: Text(l.profileSessionRevoke),
            ),
        ],
      ),
    );
  }
}
