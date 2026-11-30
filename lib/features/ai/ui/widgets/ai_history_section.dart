import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/error_text.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_badge.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_tile.dart';
import 'package:tezkor_himoya_app/core/widgets/menu_tile.dart';
import 'package:tezkor_himoya_app/core/widgets/section_header.dart';
import 'package:tezkor_himoya_app/core/widgets/skeleton.dart';
import 'package:tezkor_himoya_app/core/widgets/state_motion.dart';
import 'package:tezkor_himoya_app/features/ai/data/models/ai_chat.dart';
import 'package:tezkor_himoya_app/features/ai/logic/ai_chat_group.dart';
import 'package:tezkor_himoya_app/features/ai/ui/widgets/ai_chat_tile.dart';

/// "So'nggi suhbatlar": AI chatlar tarixi 4 holatda — yuklanmoqda (skelet),
/// xato ("Qayta urinish"), bo'sh va ro'yxat. Ro'yxat bugun / kecha / shu
/// hafta / oldinroq guruhlariga bo'linadi (hech bir chatda sana bo'lmasa —
/// bitta guruh). Holatlar yumshoq almashadi.
class AiHistorySection extends StatelessWidget {
  const AiHistorySection({super.key, required this.value, required this.onRetry, required this.onOpen});

  final AsyncValue<List<AiChat>> value;
  final VoidCallback onRetry;
  final ValueChanged<AiChat> onOpen;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final Widget body = value.when(
      skipLoadingOnRefresh: true,
      skipLoadingOnReload: true,
      loading: () => const _HistorySkeleton(key: ValueKey('loading')),
      error: (e, _) => _HistoryError(key: const ValueKey('error'), error: e, onRetry: onRetry),
      data: (chats) => chats.isEmpty
          ? const _HistoryEmpty(key: ValueKey('empty'))
          : _HistoryGroups(key: const ValueKey('data'), chats: chats, onOpen: onOpen),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(title: l.aiHistoryTitle),
        AnimatedSwitcher(
          duration: reduceMotionOf(context) ? Duration.zero : const Duration(milliseconds: 240),
          layoutBuilder: (current, previous) => Stack(
            alignment: Alignment.topCenter,
            children: [...previous, ?current],
          ),
          child: body,
        ),
      ],
    );
  }
}

class _HistoryGroups extends StatelessWidget {
  const _HistoryGroups({super.key, required this.chats, required this.onOpen});

  final List<AiChat> chats;
  final ValueChanged<AiChat> onOpen;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    List<Widget> tiles(Iterable<AiChat> items) => [for (final c in items) AiChatTile(chat: c, onTap: () => onOpen(c))];
    if (!chats.any((c) => c.updatedAt != null)) return MenuGroup(children: tiles(chats));
    final now = DateTime.now();
    final buckets = {for (final g in AiChatGroup.values) g: <AiChat>[]};
    for (final c in chats) {
      buckets[aiChatGroupOf(c.updatedAt, now)]!.add(c);
    }
    final groups = [for (final g in AiChatGroup.values) if (buckets[g]!.isNotEmpty) g];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < groups.length; i++) ...[
          if (i > 0) const SizedBox(height: 16),
          MenuGroup(title: _groupLabel(l, groups[i]), children: tiles(buckets[groups[i]]!)),
        ],
      ],
    );
  }

  static String _groupLabel(AppLocalizations l, AiChatGroup g) => switch (g) {
        AiChatGroup.today => l.aiGroupToday,
        AiChatGroup.yesterday => l.aiGroupYesterday,
        AiChatGroup.week => l.aiGroupWeek,
        AiChatGroup.older => l.aiGroupOlder,
      };
}

/// Hali chat yo'q: kichik belgi, sarlavha va izoh (savol maydoni tepada).
class _HistoryEmpty extends StatelessWidget {
  const _HistoryEmpty({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return AppCard(
      padding: const EdgeInsets.fromLTRB(18, 22, 18, 22),
      child: Column(
        children: [
          // Fonsiz, jonli belgi — doira foni olib tashlangan (2026-11-19). "Yozmoqda…"
          // nuqtalari yo'q: shu sahifadagi haqiqiy "TH AI yozmoqda" belgisiga o'xshamasin.
          const IconBadge(icon: AppIcons.duoChats, size: 60, motion: StateMotion.float),
          const SizedBox(height: 4),
          Text(l.aiNoChats, textAlign: TextAlign.center, style: theme.textTheme.titleSmall),
          const SizedBox(height: 4),
          Text(
            l.aiNoChatsHint,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant, height: 1.4),
          ),
        ],
      ),
    );
  }
}

/// Tarixni o'qib bo'lmadi: sabab va "Qayta urinish" (savol berish ishlayveradi).
class _HistoryError extends StatelessWidget {
  const _HistoryError({super.key, required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final offline = error is ApiError && (error as ApiError).isNetwork;
    return AppCard(
      padding: const EdgeInsets.fromLTRB(16, 14, 12, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IconTile(
                icon: offline ? AppIcons.offline : AppIcons.warning,
                size: 38,
                color: offline ? cs.onSurfaceVariant : cs.error,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    errorText(context, error),
                    style: theme.textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant, height: 1.4),
                  ),
                ),
              ),
            ],
          ),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton.icon(
              onPressed: onRetry,
              icon: const Icon(AppIcons.refresh, size: 18),
              label: Text(l.commonRetry),
            ),
          ),
        ],
      ),
    );
  }
}

/// Yuklanmoqda: chat qatorlari shaklidagi skelet.
class _HistorySkeleton extends StatelessWidget {
  const _HistorySkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (var i = 0; i < 3; i++)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  const Skeleton(width: 38, height: 38, radius: 11),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Skeleton(width: i == 1 ? 140 : 190, height: 13),
                        const SizedBox(height: 8),
                        Skeleton(width: i == 2 ? 120 : 230, height: 11),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
