import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/workspace/client_chat_files.dart';
import 'package:tezkor_himoya_app/features/workspace/ui/widgets/ws_glyph.dart';
import 'package:tezkor_himoya_app/features/workspace/ui/widgets/ws_item_tile.dart';

/// Mijoz papkasining tepasidagi "Chatdagi fayllar" (2026-11-26): mijoz bilan chatlardagi hujjat, rasm va ovozli
/// xabarlar soni; bosilsa — ularning ro'yxati ([onOpen]). Papka kartasi kabi, "⋮" o'rnida "›".
class WsChatFilesTile extends ConsumerWidget {
  const WsChatFilesTile({super.key, required this.clientId, required this.onOpen});

  final String clientId;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final muted = theme.textTheme.bodySmall!.copyWith(color: cs.onSurfaceVariant, height: 1.35);
    final files = ref.watch(clientChatFilesProvider(clientId));
    final n = files.value?.length;
    final voices = files.value?.where((f) => f.kind == ChatFileKind.voice).length ?? 0;
    return AppCard(
      onTap: onOpen,
      padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
      child: Semantics(
        button: true,
        child: Row(
          children: [
            SizedBox.square(
              dimension: WsItemTile.glyphSize,
              child: Stack(
                children: [
                  const Positioned.fill(child: WsGlyph.folder()),
                  Positioned.fill(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 14),
                      child: Icon(AppIcons.chatFill, size: 16, color: Colors.white.withValues(alpha: 0.95)),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FitText(
                    l.workspaceChatFiles,
                    style: theme.textTheme.titleSmall!.copyWith(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 4),
                  FitText(
                    n == null
                        ? (files.isLoading ? ' ' : l.workspaceChatFilesFailed)
                        : (n == 0
                              ? l.workspaceChatFilesEmpty
                              : [l.workspaceItems(n), if (voices > 0) l.workspaceChatVoices(voices)].join(' · ')),
                    style: muted,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            ExcludeSemantics(child: Icon(AppIcons.chevronRight, color: cs.onSurfaceVariant)),
          ],
        ),
      ),
    );
  }
}
