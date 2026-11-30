import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/inline_action.dart';

import 'package:tezkor_himoya_app/features/workspace/data/models/ws_transcript.dart';
import 'package:tezkor_himoya_app/features/workspace/ui/widgets/ws_stt_text.dart';

/// Fayl kartasidagi matn holati (MOBILE STT §6 "Badges"):
///
/// - so'ralmagan — hech narsa (vidjet chizilmaydi);
/// - navbatda / o'girilmoqda — ko'k kapsula (harakatsiz: tinch turganda kadr yo'q);
/// - matn tayyor — 48 pt ko'k amal "Matn tayyor ›" (bosilsa — matn sahifasi);
/// - xato — qizil kapsula, sababi va "Qayta urinish";
/// - audio emas (415) — kulrang kapsula.
///
/// [interactive] = false (tanlash rejimi) — amallar o'rnida faqat kapsula.
class WsSttBadge extends StatelessWidget {
  const WsSttBadge({
    super.key,
    required this.status,
    this.errorCode = '',
    this.notAudio = false,
    this.onOpen,
    this.onRetry,
    this.interactive = true,
  });

  final WsSttStatus status;
  final String errorCode;
  final bool notAudio;
  final VoidCallback? onOpen;
  final VoidCallback? onRetry;
  final bool interactive;

  /// Chizadigan narsa bormi.
  static bool shows(WsSttStatus status, {bool notAudio = false}) => notAudio || status != WsSttStatus.notRequested;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    if (notAudio) return WsSttPill(icon: AppIcons.micOff, label: l.workspaceSttNotAudio, tone: WsSttTone.neutral);
    return switch (status) {
      WsSttStatus.notRequested => const SizedBox.shrink(),
      WsSttStatus.queued => WsSttPill(icon: AppIcons.hourglass, label: l.workspaceSttQueued),
      WsSttStatus.processing => WsSttPill(icon: AppIcons.waveform, label: l.workspaceSttProcessing),
      WsSttStatus.ready =>
        interactive && onOpen != null
            ? InlineAction(
                key: const ValueKey('ws-stt-open'),
                label: l.workspaceSttReady,
                icon: AppIcons.checks,
                onPressed: onOpen,
              )
            : WsSttPill(icon: AppIcons.checks, label: l.workspaceSttReady),
      WsSttStatus.failed => _Failed(reason: WsSttText.failure(l, errorCode), onRetry: interactive ? onRetry : null),
    };
  }
}

/// Kapsula ohangi: ko'k (jarayon, tayyor), kulrang (audio emas), qizil (xato).
enum WsSttTone { info, neutral, danger }

/// Kichik holat kapsulasi: belgi va yozuv (o'raladi, "…" yo'q). Bosilmaydi.
class WsSttPill extends StatelessWidget {
  const WsSttPill({super.key, required this.icon, required this.label, this.tone = WsSttTone.info});

  final IconData icon;
  final String label;
  final WsSttTone tone;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    // Qorong'i temada ko'k matn ochroq (fonda kontrast ≥ 4.5:1).
    final blue = dark ? Color.lerp(cs.primary, cs.onPrimaryContainer, 0.35)! : cs.primary;
    final (bg, fg) = switch (tone) {
      WsSttTone.info => (dark ? cs.primaryContainer.withValues(alpha: 0.5) : cs.primary.withValues(alpha: 0.08), blue),
      WsSttTone.neutral => (cs.onSurface.withValues(alpha: 0.06), cs.onSurfaceVariant),
      WsSttTone.danger => (cs.errorContainer, dark ? cs.onErrorContainer : cs.error),
    };
    return Semantics(
      container: true,
      child: DecoratedBox(
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(8, 4, 10, 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ExcludeSemantics(child: Icon(icon, size: 14, color: fg)),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  label,
                  style: theme.textTheme.labelMedium?.copyWith(color: fg, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Failed extends StatelessWidget {
  const _Failed({required this.reason, required this.onRetry});

  final String reason;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final retry = onRetry;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        MergeSemantics(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              WsSttPill(icon: AppIcons.warning, label: l.workspaceSttFailed, tone: WsSttTone.danger),
              const SizedBox(height: 4),
              Text(reason, style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant, height: 1.35)),
            ],
          ),
        ),
        if (retry != null) ...[
          const SizedBox(height: 6),
          InlineAction(
            key: const ValueKey('ws-stt-retry'),
            label: l.commonRetry,
            icon: AppIcons.refresh,
            chevron: false,
            onPressed: retry,
          ),
        ],
      ],
    );
  }
}
