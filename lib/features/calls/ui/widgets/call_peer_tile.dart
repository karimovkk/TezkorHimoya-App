import 'dart:math' as math;

import 'package:livekit_client/livekit_client.dart' as lk;
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/theme/app_text.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/features/calls/logic/call_view_state.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/call_avatar.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/recording/rec_dot.dart';

/// Video kadri ([lk.VideoTrack]): standart — qutini to'liq to'ldiradi
/// ([fit] `cover`); ulashilgan ekran — butunligicha ko'rinadi (`contain`).
/// Old kamerada o'z kadri ko'zgudagidek (LiveKit `auto`). [CallVideoScope]
/// ostida — o'rnida berilgan rasm (dizayn ko'rinishi; kamera va tarmoqsiz).
class CallVideoView extends StatelessWidget {
  const CallVideoView({super.key, required this.track, this.fit = lk.VideoViewFit.cover});

  final lk.VideoTrack track;
  final lk.VideoViewFit fit;

  @override
  Widget build(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<CallVideoScope>();
    if (scope != null) return scope.builder(context, track);
    return lk.VideoTrackRenderer(track, fit: fit);
  }
}

/// [CallVideoView] o'rnida boshqa ko'rinish (dizayn ko'rinishlari, testlar).
class CallVideoScope extends InheritedWidget {
  const CallVideoScope({super.key, required this.builder, required super.child});

  final Widget Function(BuildContext context, lk.VideoTrack track) builder;

  @override
  bool updateShouldNotify(CallVideoScope old) => old.builder != builder;
}

/// Bitta ishtirokchi (bir necha kishilik uchrashuv katagi): video bo'lsa —
/// video, bo'lmasa avatar; pastda ismi va mikrofoni o'chiqligi; gapirayotgan
/// bo'lsa — ko'k hoshiya; uchrashuvni yozib olayotgan bo'lsa — ism oldida
/// qizil nuqta.
///
/// Sahna (2026-11-23): [onTap] — plitkani bosib mahkamlash (yoki katta
/// plitkada — bo'shatish); [pinned] — o'ng yuqorida mahkamlash belgisi;
/// [compact] — pastki qatordagi kichik plitka (ism shrifti kichik, sig'masa
/// kichrayadi — "…" yo'q); [showScreen] — ishtirokchining ulashgan ekrani
/// (butunligicha, ism o'rnida «X ekrani»). Ekran ulashayotgan odamning
/// plitkasida faqat kamerasi (ekrani alohida plitkada yoki sahnada).
class CallPeerTile extends StatelessWidget {
  const CallPeerTile({
    super.key,
    required this.peer,
    this.photoUrl = '',
    this.recording = false,
    this.onTap,
    this.pinned = false,
    this.compact = false,
    this.showScreen = false,
    this.tapHint,
  });

  final CallPeer peer;

  /// Ishtirokchi rasmi (`GET call` ro'yxatidan; '' — bosh harflar).
  final String photoUrl;

  /// Shu ishtirokchi uchrashuvni yozib olmoqda.
  final bool recording;

  /// Plitka bosilganda (null — bosilmaydi).
  final VoidCallback? onTap;

  /// Mahkamlangan (katta plitkada belgi).
  final bool pinned;

  /// Pastki qatordagi kichik plitka.
  final bool compact;

  /// Kamera o'rnida ulashilgan ekran.
  final bool showScreen;

  /// Ekran o'quvchi uchun bosish izohi ("Katta ko'rsatish" / "Mahkamlashni olib tashlash").
  final String? tapHint;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final name = peer.name.isNotEmpty ? peer.name : l.callsSomeone;
    final screen = showScreen ? peer.screen : null;
    final video = screen ?? peer.camera;
    final radius = BorderRadius.circular(compact ? 16 : 20);
    final label = showScreen ? l.callQualityScreenOf(name) : name;
    final tile = DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        borderRadius: radius,
        border: Border.all(
          color: peer.speaking && !showScreen ? AppColors.callBlueOnDark : AppColors.callOnDark.withValues(alpha: 0.1),
          width: peer.speaking && !showScreen ? 3 : 0.8,
        ),
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Stack(
          fit: StackFit.expand,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: AppColors.callBackground,
                ),
              ),
            ),
            if (video != null)
              CallVideoView(track: video, fit: screen != null ? lk.VideoViewFit.contain : lk.VideoViewFit.cover)
            else
              LayoutBuilder(
                builder: (context, box) => Center(
                  child: CallAvatar(
                    name: peer.name,
                    photoUrl: photoUrl,
                    size: math.min(compact ? 56 : 96, math.min(box.maxWidth, box.maxHeight) * 0.5),
                    reserve: false,
                  ),
                ),
              ),
            Positioned(
              left: compact ? 6 : 8,
              right: compact ? 6 : 8,
              bottom: compact ? 6 : 8,
              child: Align(
                alignment: AlignmentDirectional.bottomStart,
                child: _NameLabel(
                  name: label,
                  compact: compact,
                  recording: recording && !showScreen,
                  micMuted: peer.micMuted && !showScreen,
                  screen: showScreen,
                ),
              ),
            ),
            if (pinned)
              Positioned(
                top: compact ? 6 : 10,
                right: compact ? 6 : 10,
                child: _PinBadge(label: l.callQualityPinned, small: compact),
              ),
          ],
        ),
      ),
    );
    final tap = onTap;
    if (tap == null) return tile;
    return Semantics(
      button: true,
      selected: pinned,
      label: label,
      value: pinned ? l.callQualityPinned : null,
      hint: tapHint,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: tap,
        child: ExcludeSemantics(child: tile),
      ),
    );
  }
}

/// Plitka pastidagi ism (qorong'i shaffof kapsula). Ism sig'masa shrift
/// kichrayadi (so'z bo'linmaydi, "…" yo'q).
class _NameLabel extends StatelessWidget {
  const _NameLabel({
    required this.name,
    required this.compact,
    required this.recording,
    required this.micMuted,
    required this.screen,
  });

  final String name;
  final bool compact;
  final bool recording;
  final bool micMuted;
  final bool screen;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final style = TextStyle(
      fontFamily: AppText.body,
      fontSize: compact ? 11.5 : 13,
      height: 1.25,
      fontWeight: FontWeight.w600,
      color: AppColors.callOnDark,
    );
    // Ism (qo'ng'iroq sarlavhasidagidek) matn kattaligi ≤ 1,3×; tor plitkada
    // eng uzun so'z sig'guncha shrift kichrayadi — qatorlar soni cheklanmaydi,
    // "…" yo'q (avval 2 qator edi — 320 pt va katta matnda kesilardi).
    final text = MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3)),
      child: FitText(name, style: style, minScale: 0.6),
    );
    return Container(
      padding: EdgeInsets.symmetric(horizontal: compact ? 7 : 9, vertical: compact ? 4 : 5),
      decoration: BoxDecoration(
        color: AppColors.callShade.withValues(alpha: 0.46),
        borderRadius: BorderRadius.circular(compact ? 10 : 12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (screen) ...[
            Icon(AppIcons.monitor, size: compact ? 12 : 14, color: AppColors.callOnDark),
            const SizedBox(width: 5),
          ],
          if (recording) ...[RecDot(semanticLabel: l.callRecordingA11y), const SizedBox(width: 6)],
          if (micMuted) ...[
            Icon(
              AppIcons.callMicOff,
              size: compact ? 12 : 14,
              color: AppColors.callOnDark,
              semanticLabel: l.callsMicOff,
            ),
            const SizedBox(width: 5),
          ],
          Flexible(child: text),
        ],
      ),
    );
  }
}

/// Mahkamlangan plitka belgisi: qorong'i shaffof doirada mahkamlash belgisi.
class _PinBadge extends StatelessWidget {
  const _PinBadge({required this.label, required this.small});

  final String label;
  final bool small;

  @override
  Widget build(BuildContext context) {
    final size = small ? 26.0 : 32.0;
    return Semantics(
      label: label,
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.callShade.withValues(alpha: 0.46),
          border: Border.all(color: AppColors.callOnDark.withValues(alpha: 0.18), width: 0.8),
        ),
        child: Icon(AppIcons.pushPinFill, size: small ? 13 : 16, color: AppColors.callOnDark),
      ),
    );
  }
}
