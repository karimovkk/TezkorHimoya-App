import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';

import '../voice_note_file.dart';
import '../voice_player.dart';
import '../voice_recorder.dart';
import 'voice_note_player_view.dart';
import 'voice_waveform.dart';

/// Yozish paneli (yozish maydoni o'rnida): yozilayotganda — jonli to'lqin,
/// vaqt va holat ("Yozilmoqda · 10 daqiqagacha", oxirgi 30 soniyada —
/// "N soniya qoldi"), pauza/davom, "To'xtatib eshitish"; tayyor yozuvda —
/// pleer (eshitib ko'rish). Har doim: "O'chirish" (chapda) va "Yuborish"
/// (o'ngda, ko'k doira).
///
/// Ilova fonga o'tsa yozuv pauzaga qo'yiladi (mikrofon bexabar yoqiq qolmasin).
class VoiceNoteRecorderBar extends ConsumerStatefulWidget {
  const VoiceNoteRecorderBar({super.key, required this.onSend});

  /// Tayyor yozuv (fayl endi chaqiruvchiniki: yuborilgach o'chiradi).
  final ValueChanged<VoiceNoteFile> onSend;

  /// Eshitib ko'rish pleerining kalit boshi.
  static const reviewPrefix = 'voice-review:';

  @override
  ConsumerState<VoiceNoteRecorderBar> createState() => _VoiceNoteRecorderBarState();
}

class _VoiceNoteRecorderBarState extends ConsumerState<VoiceNoteRecorderBar> {
  late final AppLifecycleListener _lifecycle;

  VoiceRecorderController get _rec => ref.read(voiceRecorderProvider.notifier);

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onHide: () => unawaited(_rec.pause()));
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _stopReview() => ref.read(voicePlayerProvider.notifier).stopOwner(VoiceNoteRecorderBar.reviewPrefix);

  Future<void> _send() async {
    final l = AppLocalizations.of(context);
    _stopReview();
    final note = await _rec.finish();
    if (!mounted) return;
    if (note == null) {
      showSnack(context, l.voiceNoteTooShort);
      return;
    }
    widget.onSend(note);
  }

  Future<void> _stop() async {
    final l = AppLocalizations.of(context);
    final ok = await _rec.stop();
    if (!ok && mounted) showSnack(context, l.voiceNoteTooShort);
  }

  Future<void> _discard() async {
    _stopReview();
    await _rec.discard();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final s = ref.watch(voiceRecorderProvider);
    final note = s.note;
    final review = s.phase == VoiceRecPhase.review && note != null;
    final busy = s.phase == VoiceRecPhase.starting || s.phase == VoiceRecPhase.stopping;
    final left = VoiceRecorderController.limit - s.elapsed;
    final String status;
    if (review) {
      status = s.limitReached ? l.voiceNoteLimitReached : l.voiceNoteReview;
    } else if (s.phase == VoiceRecPhase.paused) {
      status = l.voiceNotePaused;
    } else if (s.phase == VoiceRecPhase.recording && left <= const Duration(seconds: 30)) {
      status = l.voiceNoteRecLeft(left.inSeconds.clamp(0, 30));
    } else {
      status = l.voiceNoteRecHint;
    }
    final muted = theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant);

    final Widget top;
    if (review) {
      top = VoiceNotePlayerView(
        key: ValueKey(note.path),
        id: '${VoiceNoteRecorderBar.reviewPrefix}${note.path}',
        load: () async => VoiceClip(bytes: await File(note.path).readAsBytes(), hint: 'm4a', duration: note.duration),
        duration: note.duration,
        levels: note.levels,
        width: MediaQuery.sizeOf(context).width - 40,
      );
    } else {
      final live = s.phase == VoiceRecPhase.recording;
      final level = s.levels.isEmpty ? 0.0 : s.levels.last;
      top = Row(
        children: [
          // Jonli nuqta: ovoz balandligiga qarab "yonadi" (alohida animatsiya yo'q).
          SizedBox.square(
            dimension: 48,
            child: Center(
              child: Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: live
                      ? cs.primary.withValues(alpha: 0.45 + 0.55 * level.clamp(0, 1))
                      : cs.onSurfaceVariant.withValues(alpha: 0.5),
                ),
              ),
            ),
          ),
          Text(
            formatVoiceDuration(s.elapsed),
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: VoiceWaveform(
              levels: s.levels,
              live: true,
              height: 30,
              active: cs.primary,
              inactive: cs.onSurfaceVariant.withValues(alpha: 0.3),
            ),
          ),
          const SizedBox(width: 8),
        ],
      );
    }

    final iconStyle = IconButton.styleFrom(foregroundColor: cs.onSurfaceVariant, minimumSize: const Size(48, 48));
    return Semantics(
      container: true,
      label: l.voiceNoteLabel,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            top,
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 12, end: 8, top: 2),
              child: Text(status, style: muted),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                IconButton(
                  key: const ValueKey('voice-discard'),
                  tooltip: l.voiceNoteDiscard,
                  onPressed: busy ? null : _discard,
                  style: IconButton.styleFrom(foregroundColor: cs.error, minimumSize: const Size(48, 48)),
                  icon: const Icon(AppIcons.delete, size: 23),
                ),
                const Spacer(),
                if (s.live) ...[
                  IconButton(
                    key: const ValueKey('voice-pause'),
                    tooltip: s.phase == VoiceRecPhase.paused ? l.voiceNoteResume : l.voiceNotePause,
                    onPressed: s.phase == VoiceRecPhase.paused
                        ? () => unawaited(_rec.resume())
                        : () => unawaited(_rec.pause()),
                    style: iconStyle,
                    icon: Icon(s.phase == VoiceRecPhase.paused ? AppIcons.micFill : AppIcons.pauseFill, size: 24),
                  ),
                  IconButton(
                    key: const ValueKey('voice-stop'),
                    tooltip: l.voiceNoteStop,
                    onPressed: () => unawaited(_stop()),
                    style: iconStyle,
                    icon: const Icon(AppIcons.stopFill, size: 22),
                  ),
                  const SizedBox(width: 4),
                ],
                IconButton.filled(
                  key: const ValueKey('voice-send'),
                  tooltip: l.commonSend,
                  onPressed: busy ? null : () => unawaited(_send()),
                  style: IconButton.styleFrom(
                    backgroundColor: cs.primary,
                    foregroundColor: cs.onPrimary,
                    disabledBackgroundColor: cs.surfaceContainerHigh,
                    fixedSize: const Size(48, 48),
                    minimumSize: const Size(48, 48),
                  ),
                  icon: const Icon(AppIcons.sendFill, size: 20),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
