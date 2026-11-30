import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_tile.dart';
import 'package:tezkor_himoya_app/features/ai/data/models/ai_chat.dart';
import 'package:tezkor_himoya_app/features/ai/logic/markdown/agent_markdown.dart';

/// Chatlar tarixidagi qator (`MenuGroup` kartasi ichida): belgi, nom,
/// oxirgi xabar (bir qator) va vaqt.
class AiChatTile extends StatelessWidget {
  const AiChatTile({super.key, required this.chat, required this.onTap});

  final AiChat chat;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final last = chat.lastMessage;
    final time = _when(chat.updatedAt);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            const IconTile(icon: AppIcons.chatText, size: 38),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          chat.title.isEmpty ? l.aiNewChat : serverText(context, chat.title),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall,
                        ),
                      ),
                      if (time.isNotEmpty) ...[
                        const SizedBox(width: 8),
                        Text(time, style: theme.textTheme.labelSmall?.copyWith(color: cs.onSurfaceVariant)),
                      ],
                    ],
                  ),
                  if (last != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      serverText(context, mdPlain(last)),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Bugun va kecha — soat (kun guruh sarlavhasida), keyin — qisqa sana.
  static String _when(DateTime? at) {
    if (at == null) return '';
    final d = at.toLocal();
    final now = DateTime.now();
    final day = DateTime(d.year, d.month, d.day);
    final today = DateTime(now.year, now.month, now.day);
    if (!day.isBefore(today.subtract(const Duration(days: 1)))) return formatTime(d);
    return d.year == now.year ? DateFormat('dd.MM').format(d) : formatDate(d);
  }
}
