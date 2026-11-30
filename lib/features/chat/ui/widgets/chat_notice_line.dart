import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/contact_guard.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';

import '../../data/models/secure_message.dart';
import '../../logic/chat_text.dart';

/// `system` yoki `result` xabari: kimdir gapirmayapti, backend xona haqida
/// xabar beryapti — pufakcha emas, markazdagi ohangli karta (turi so'z bilan
/// yozilgan; natija — och ko'k, tizim xabari — kulrang; yashil yo'q).
class ChatNoticeLine extends StatelessWidget {
  const ChatNoticeLine({super.key, required this.message});

  final SecureMessage message;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final result = message.messageType == 'result';
    final (bg, fg) = (result ? AppTone.info : AppTone.neutral).colors(theme.colorScheme);
    final content = message.content;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 340),
          child: DecoratedBox(
            decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(14)),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 9, 14, 10),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(result ? AppIcons.completed : AppIcons.info, size: 15, color: fg),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          result ? l.chatNoticeResult : l.chatNoticeSystem,
                          style: theme.textTheme.labelMedium?.copyWith(color: fg, fontWeight: FontWeight.w700),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        formatTime(message.createdAt),
                        style: theme.textTheme.labelSmall?.copyWith(color: fg.withValues(alpha: 0.75)),
                      ),
                    ],
                  ),
                  if (content == metadataOnly) ...[
                    const SizedBox(height: 3),
                    Text(
                      l.chatHiddenContent,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(color: fg, fontStyle: FontStyle.italic),
                    ),
                  ] else if (content.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      // Tizim xabari — backend matni (ilova yozuvida); natija — mutaxassis matni.
                      result ? maskContacts(content) : serverText(context, maskContacts(content)),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(color: fg, height: 1.4),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
