import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';

import '../voice_player.dart';

/// Telegram'dagi mini pleer (2026-11-26): ovozli xabar chatdan chiqilganda ham eshitilaveradi —
/// ro'yxat tepasida ingichka panel: ⏯, kim va "Ovozli xabar", tezlik (1× · 1,5× · 2×), ×; pastda
/// ko'k chiziq — qancha eshitilgani. Panel bosilsa — [onOpen] (o'sha chat). Silliq tushib chiqadi.
///
/// [show] — shu sahifada ko'rsatilsinmi (masalan, o'z xonasining ovozi chat ichida ko'rinmaydi).
class VoiceMiniPlayer extends ConsumerWidget {
  const VoiceMiniPlayer({super.key, this.onOpen, this.show});

  final void Function(String id)? onOpen;
  final bool Function(String id)? show;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(voicePlayerProvider);
    final visible =
        s.id.isNotEmpty &&
        s.title.isNotEmpty &&
        (s.playing || s.loading || s.position > Duration.zero) &&
        (show?.call(s.id) ?? true);
    final motion = motionDurationOf(context, const Duration(milliseconds: 260));
    return AnimatedSwitcher(
      duration: motion,
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, a) => SizeTransition(
        sizeFactor: a,
        alignment: Alignment.topCenter,
        child: FadeTransition(opacity: a, child: child),
      ),
      child: visible ? _Bar(key: const ValueKey('voice-mini'), state: s, onOpen: onOpen) : const SizedBox.shrink(),
    );
  }
}

class _Bar extends ConsumerWidget {
  const _Bar({super.key, required this.state, this.onOpen});

  final VoicePlayerState state;
  final void Function(String id)? onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final player = ref.read(voicePlayerProvider.notifier);
    final rate = state.rate == 1 ? '1×' : (state.rate == 1.5 ? '1,5×' : '2×');
    final progress = state.progressOf(state.id);
    return Material(
      color: theme.brightness == Brightness.dark ? cs.surfaceContainer : cs.surface,
      child: InkWell(
        onTap: onOpen == null ? null : () => onOpen!(state.id),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 2, 4, 2),
              child: Row(
                children: [
                  IconButton(
                    key: const ValueKey('voice-mini-toggle'),
                    tooltip: state.playing ? l.voiceNotePause : l.voiceNotePlay,
                    onPressed: () => unawaited(player.togglePlaying()),
                    icon: Icon(state.playing ? AppIcons.pauseFill : AppIcons.playFill, color: cs.primary, size: 22),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          state.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        Text(
                          l.voiceNoteMini,
                          maxLines: 1,
                          style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    key: const ValueKey('voice-mini-rate'),
                    onPressed: () => unawaited(player.cycleRate()),
                    style: TextButton.styleFrom(minimumSize: const Size(48, 40)),
                    child: Text(rate, style: theme.textTheme.labelLarge?.copyWith(color: cs.primary)),
                  ),
                  IconButton(
                    key: const ValueKey('voice-mini-close'),
                    tooltip: l.commonClose,
                    onPressed: () => unawaited(player.stop()),
                    icon: Icon(AppIcons.close, size: 20, color: cs.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            SizedBox(
              height: 2,
              child: Align(
                alignment: Alignment.centerLeft,
                child: FractionallySizedBox(
                  widthFactor: progress,
                  child: ColoredBox(color: cs.primary),
                ),
              ),
            ),
            Divider(height: 0.6, thickness: 0.6, color: cs.outlineVariant),
          ],
        ),
      ),
    );
  }
}
