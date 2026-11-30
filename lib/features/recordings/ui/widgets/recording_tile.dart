import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/recording/meeting_recording.dart';
import 'package:tezkor_himoya_app/core/recording/rec_meta_text.dart';
import 'package:tezkor_himoya_app/core/recording/recording_text.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_tile.dart';
import 'package:tezkor_himoya_app/core/widgets/status_chip.dart';

/// Bitta yozuv: fonsiz to'lqin belgisi, nom (kesilmaydi), "14:05 · 01:23 ·
/// 2.5 MB", kim rozi bo'lgan / ruxsat bergan / xabardor qilingan, "Tiklangan"
/// (kulrang) va o'ngda 48 pt "Tinglash" tugmasi. Karta bosilsa — amallar.
class RecordingTile extends StatelessWidget {
  const RecordingTile({super.key, required this.recording, required this.onTap, required this.onPlay});

  final MeetingRecording recording;
  final VoidCallback onTap;
  final VoidCallback onPlay;

  /// Ro'yxatdagi nom ('' — "Uchrashuv").
  static String titleOf(AppLocalizations l, MeetingRecording r) =>
      r.title.trim().isNotEmpty ? r.title.trim() : l.recordingsUntitled;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final text = theme.textTheme;
    final r = recording;
    final muted = text.bodySmall?.copyWith(color: cs.onSurfaceVariant, height: 1.35);
    final meta = [formatTime(r.createdAt), RecordingText.duration(r.durationMs), RecordingText.size(r.sizeBytes)];
    // Ismi noma'lum ishtirokchi ham ro'yxatda qoladi ("Kimdir"; id yon faylda).
    String join(List<String> list) => list.map((n) => n.trim().isNotEmpty ? n.trim() : l.callsSomeone).join(', ');
    final names = join(r.consentBy);
    final consent = names.isEmpty
        ? null
        : r.role == RecorderRole.client
        ? l.recordingsAllowedBy(names)
        : l.recordingsConsentBy(names);
    final notified = r.notified.isEmpty ? null : l.recordingsNotified(join(r.notified));
    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 2),
        Text(titleOf(l, r), style: text.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
        const SizedBox(height: 3),
        RecMetaText(meta, style: muted?.copyWith(fontFeatures: const [FontFeature.tabularFigures()])),
        if (consent != null) ...[const SizedBox(height: 2), Text(consent, style: muted)],
        if (notified != null) ...[const SizedBox(height: 2), Text(notified, style: muted)],
        if (r.recovered) ...[
          const SizedBox(height: 6),
          StatusChip(label: l.recordingsRecovered, tone: AppTone.neutral, wrap: true),
        ],
      ],
    );
    final play = _PlayButton(label: l.recordingsPlay, onPressed: onPlay);
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(8, 12, 8, 12),
      child: LayoutBuilder(
        builder: (context, c) {
          // Tor joyda (katta matn): matn butun enida, "Tinglash" ostida o'ngda.
          final textWidth = c.maxWidth - 44 - 8 - 4 - 48;
          final compact = textWidth < 12 * MediaQuery.textScalerOf(context).scale(14);
          if (compact) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(padding: const EdgeInsets.symmetric(horizontal: 8), child: details),
                const SizedBox(height: 6),
                Align(alignment: AlignmentDirectional.centerEnd, child: play),
              ],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const IconTile(icon: AppIcons.waveform, size: 44),
              const SizedBox(width: 8),
              Expanded(child: details),
              const SizedBox(width: 4),
              play,
            ],
          );
        },
      ),
    );
  }
}

class _PlayButton extends StatelessWidget {
  const _PlayButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Tooltip(
      message: label,
      child: Semantics(
        button: true,
        label: label,
        excludeSemantics: true,
        child: SizedBox.square(
          dimension: 48,
          child: Material(
            color: cs.primary.withValues(alpha: 0.1),
            shape: const CircleBorder(),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onPressed,
              child: Center(child: Icon(AppIcons.playFill, size: 22, color: cs.primary)),
            ),
          ),
        ),
      ),
    );
  }
}
