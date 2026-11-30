import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';

import '../voice_note_file.dart';
import '../voice_player.dart';
import 'voice_waveform.dart';

/// Ovozli xabar pleeri (pufakcha ichida va yozuvni eshitib ko'rishda):
/// o'ynatish/pauza, to'lqin bo'ylab surish (bosish yoki sudrash), tezlik
/// 1× / 1,5× / 2× va vaqt (o'ynayotganda — o'tgani, aks holda — davomiyligi).
///
/// [load] — ovoz tayyor bo'lsa (baytlar xotirada), null — hali yuklanmoqda
/// (tugmada aylana) yoki yuklanmadi ([failed] — "Qayta urinish", [onRetry]).
/// [onBrand] — ko'k (o'z) pufakcha ichida: oq ranglar.
class VoiceNotePlayerView extends ConsumerStatefulWidget {
  const VoiceNotePlayerView({
    super.key,
    required this.id,
    required this.load,
    this.duration,
    this.levels = const [],
    this.onBrand = false,
    this.failed = false,
    this.onRetry,
    this.width,
    this.trailing,
    this.title = '',
  });

  /// Kimning ovozi — mini pleerda ko'rinadi ('' — mini pleer yo'q).
  final String title;

  /// Pleerdagi kalit (ilova bo'yi yagona: masalan `chat:<xona>:<xabar>`).
  final String id;
  final Future<VoiceClip> Function()? load;
  final Duration? duration;

  /// Yozuvdagi o'lchovlar; bo'sh bo'lsa — [id] dan barqaror to'lqin.
  final List<double> levels;
  final bool onBrand;
  final bool failed;
  final VoidCallback? onRetry;

  /// Eni (berilmasa — ekranga qarab, ko'pi bilan 256).
  final double? width;

  /// Vaqt qatorining o'ng chetida (masalan, pufakchaning yuborilgan vaqti).
  final Widget? trailing;

  @override
  ConsumerState<VoiceNotePlayerView> createState() => _VoiceNotePlayerViewState();
}

class _VoiceNotePlayerViewState extends ConsumerState<VoiceNotePlayerView> {
  /// Sudralayotgan joy (0..1); null — sudralmayapti.
  double? _drag;
  late List<double> _envelope = VoiceLevels.envelope(widget.id);

  @override
  void didUpdateWidget(VoiceNotePlayerView old) {
    super.didUpdateWidget(old);
    if (old.id != widget.id) _envelope = VoiceLevels.envelope(widget.id);
  }

  VoicePlayerController get _player => ref.read(voicePlayerProvider.notifier);

  void _toggle() {
    final load = widget.load;
    if (load == null) {
      if (widget.failed) widget.onRetry?.call();
      return;
    }
    unawaited(_player.toggle(widget.id, load, title: widget.title));
  }

  void _seek(double fraction) {
    final load = widget.load;
    if (load == null) return;
    unawaited(_player.seekTo(widget.id, fraction, load, title: widget.title));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final id = widget.id;
    final s = ref.watch(
      voicePlayerProvider.select(
        (p) => (
          active: p.id == id,
          playing: p.id == id && p.playing,
          loading: p.id == id && p.loading,
          failed: p.failedId == id,
          progress: p.progressOf(id),
          position: p.id == id ? p.position : Duration.zero,
          duration: p.id == id ? p.duration : Duration.zero,
          rate: p.rate,
        ),
      ),
    );
    final ready = widget.load != null;
    final failed = widget.failed || s.failed;
    final busy = (!ready && !failed) || s.loading;
    final fg = widget.onBrand ? cs.onPrimary : cs.primary;
    final inactive = widget.onBrand ? cs.onPrimary.withValues(alpha: 0.42) : cs.primary.withValues(alpha: 0.28);
    final muted = widget.onBrand ? cs.onPrimary.withValues(alpha: 0.8) : cs.onSurfaceVariant;
    final total = s.duration > Duration.zero ? s.duration : (widget.duration ?? Duration.zero);
    final drag = _drag;
    final progress = drag ?? s.progress;
    final shownTime = drag != null && total > Duration.zero
        ? total * drag
        : (s.active && (s.playing || s.position > Duration.zero) ? s.position : total);
    final time = total > Duration.zero || s.active ? formatVoiceDuration(shownTime) : '';
    final lang = Localizations.localeOf(context).toString();
    final rate = '${NumberFormat.decimalPattern(lang).format(s.rate)}×';
    final width = widget.width ?? math.min(256.0, MediaQuery.sizeOf(context).width * 0.78 - 20);
    final levels = widget.levels.isNotEmpty ? widget.levels : _envelope;

    final IconData icon = failed && !s.loading
        ? AppIcons.refresh
        : s.playing
        ? AppIcons.pauseFill
        : AppIcons.playFill;
    final tooltip = failed && !s.loading ? l.commonRetry : (s.playing ? l.voiceNotePause : l.voiceNotePlay);

    // Bosish maydoni 48 pt; ko'rinadigan doira — 42.
    final button = Material(
      type: MaterialType.transparency,
      child: InkResponse(
        onTap: busy ? null : _toggle,
        radius: 26,
        child: SizedBox.square(
          dimension: 48,
          child: Center(
            child: DecoratedBox(
              decoration: BoxDecoration(color: widget.onBrand ? cs.onPrimary : cs.primary, shape: BoxShape.circle),
              child: SizedBox.square(
                dimension: 42,
                child: busy
                    ? Padding(
                        padding: const EdgeInsets.all(12),
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: widget.onBrand ? cs.primary : cs.onPrimary,
                        ),
                      )
                    : Icon(icon, size: 20, color: widget.onBrand ? cs.primary : cs.onPrimary),
              ),
            ),
          ),
        ),
      ),
    );

    Widget wave = VoiceWaveform(levels: levels, active: fg, inactive: inactive, progress: progress);
    if (ready && total > Duration.zero) {
      // O'lcham — to'lqinning o'zidan (pufakcha `IntrinsicWidth` ichida: LayoutBuilder ishlatilmaydi).
      double fractionAt(BuildContext ctx, Offset local) {
        final width = (ctx.findRenderObject() as RenderBox?)?.size.width ?? 0;
        return width <= 0 ? 0 : (local.dx / width).clamp(0, 1).toDouble();
      }

      final child = wave;
      wave = Builder(
        builder: (ctx) => GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: (d) => _seek(fractionAt(ctx, d.localPosition)),
          onHorizontalDragStart: (d) => setState(() => _drag = fractionAt(ctx, d.localPosition)),
          onHorizontalDragUpdate: (d) => setState(() => _drag = fractionAt(ctx, d.localPosition)),
          onHorizontalDragEnd: (_) {
            final f = _drag;
            setState(() => _drag = null);
            if (f != null) _seek(f);
          },
          onHorizontalDragCancel: () => setState(() => _drag = null),
          child: Padding(padding: const EdgeInsets.symmetric(vertical: 10), child: child),
        ),
      );
    } else {
      wave = Padding(padding: const EdgeInsets.symmetric(vertical: 10), child: wave);
    }
    // Ekran o'quvchi: ±10 % (qiymat — o'sha joydagi vaqt).
    final seekable = ready && total > Duration.zero;
    final up = math.min(1.0, progress + 0.1);
    final down = math.max(0.0, progress - 0.1);
    wave = Semantics(
      slider: seekable,
      label: l.voiceNoteSeek,
      value: seekable ? time : null,
      increasedValue: seekable ? formatVoiceDuration(total * up) : null,
      decreasedValue: seekable ? formatVoiceDuration(total * down) : null,
      onIncrease: seekable ? () => _seek(up) : null,
      onDecrease: seekable ? () => _seek(down) : null,
      child: wave,
    );

    final speed = Tooltip(
      message: l.voiceNoteSpeed,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => unawaited(_player.cycleRate()),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          child: Center(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: widget.onBrand ? cs.onPrimary.withValues(alpha: 0.18) : cs.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(9),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                child: Text(
                  rate,
                  textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.6),
                  style: theme.textTheme.labelSmall?.copyWith(color: fg, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    return SizedBox(
      width: width,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Semantics(
                button: true,
                label: '${l.voiceNoteLabel} · $tooltip',
                child: Tooltip(message: tooltip, child: button),
              ),
              const SizedBox(width: 6),
              Expanded(child: wave),
              speed,
            ],
          ),
          if (time.isNotEmpty || widget.trailing != null)
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 54),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Text(
                      time,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: muted,
                        fontWeight: FontWeight.w600,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  ?widget.trailing,
                ],
              ),
            ),
        ],
      ),
    );
  }
}
