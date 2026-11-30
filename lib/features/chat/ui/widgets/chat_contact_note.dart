import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';

/// Server kontakt ma'lumotini blokladi (`platform_contact_blocked`): qulf
/// belgisi, sarlavha va serverning filtrlangan nusxasi (`filtered_preview`).
class ChatContactNote extends StatelessWidget {
  const ChatContactNote({super.key, required this.preview, required this.onClose});

  final String preview;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final color = theme.colorScheme.onErrorContainer;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      child: DecoratedBox(
        decoration: BoxDecoration(color: theme.colorScheme.errorContainer, borderRadius: BorderRadius.circular(14)),
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(12, 8, 0, 8),
          child: Row(
            children: [
              Icon(AppIcons.shieldWarning, color: color, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l.commonContactBlocked,
                      style: theme.textTheme.bodySmall?.copyWith(color: color, fontWeight: FontWeight.w600),
                    ),
                    if (preview.trim().isNotEmpty)
                      Text(
                        preview,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(color: color, fontStyle: FontStyle.italic),
                      ),
                  ],
                ),
              ),
              IconButton(
                tooltip: l.commonClose,
                onPressed: onClose,
                icon: Icon(AppIcons.close, color: color, size: 18),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
