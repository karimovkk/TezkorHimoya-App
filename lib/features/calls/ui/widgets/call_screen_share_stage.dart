import 'dart:math' as math;

import 'package:livekit_client/livekit_client.dart' as lk;
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/theme/app_text.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/features/calls/logic/call_view_state.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/call_peer_tile.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/call_self_view.dart';

/// Suhbatdoshning ulashgan ekrani — alohida sahna (web `CallRoom.tsx`
/// 1630-1658, 2422-2426; mobil uchun):
/// - ekran butunligicha ko'rinadi (`contain`, qirqilmaydi), ikki barmoq bilan
///   1–4 marta kattalashtiriladi va suriladi; ikki marta bosish —
///   bosilgan joyni 2,5 marta yaqinlashtiradi yoki asl o'lchamga qaytaradi;
///   kattalashtirilganda chapda «Asl o'lcham» tugmasi;
/// - tepada chapda «X ekranini ko'rsatmoqda» (ism uzun bo'lsa qatorga
///   o'raladi — "…" yo'q);
/// - ulashuvchining kamerasi (yoqiq bo'lsa) — o'ng tepada sudraladigan kichik
///   oyna ([CallSelfView] uslubi); bosilsa — [onCamera] (kamerasi katta).
///
/// [padding] — ekran qo'yiladigan joy (tepadagi sarlavha, pastdagi panel va
/// plitkalar qatori chiqarib tashlangan). Telefondan o'z ekranini ulashish
/// yo'q (web ham bermaydi). "Harakatni kamaytirish"da yaqinlashish darhol.
/// Tinch turganda kadr so'ralmaydi (faqat videoning o'zi).
class CallScreenShareStage extends StatefulWidget {
  const CallScreenShareStage({super.key, required this.peer, this.padding = EdgeInsets.zero, this.onCamera});

  /// Ulashuvchi ([CallPeer.screen] bo'lishi shart).
  final CallPeer peer;
  final EdgeInsets padding;
  final VoidCallback? onCamera;

  /// Ikki marta bosilganda yaqinlashish.
  static const doubleTapScale = 2.5;
  static const maxScale = 4.0;

  @override
  State<CallScreenShareStage> createState() => CallScreenShareStageState();
}

/// Holat — kattalashtirish testlarda tekshiriladi.
class CallScreenShareStageState extends State<CallScreenShareStage> with SingleTickerProviderStateMixin {
  final transform = TransformationController();
  late final AnimationController _anim = AnimationController(vsync: this);
  Animation<Matrix4>? _tween;
  Offset _tapAt = Offset.zero;
  bool _zoomed = false;

  /// Hozir kattalashtirilganmi (asl o'lchamdan katta).
  bool get zoomed => _zoomed;

  @override
  void initState() {
    super.initState();
    transform.addListener(_onTransform);
    _anim.addListener(() {
      final t = _tween;
      if (t != null) transform.value = t.value;
    });
  }

  @override
  void didUpdateWidget(CallScreenShareStage oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Boshqa odam ulasha boshladi — asl o'lchamdan.
    if (oldWidget.peer.identity != widget.peer.identity || !identical(oldWidget.peer.screen, widget.peer.screen)) {
      reset();
    }
  }

  @override
  void dispose() {
    transform.removeListener(_onTransform);
    transform.dispose();
    _anim.dispose();
    super.dispose();
  }

  void _onTransform() {
    final z = transform.value.getMaxScaleOnAxis() > 1.01;
    if (z != _zoomed && mounted) setState(() => _zoomed = z);
  }

  /// Asl o'lchamga qaytaradi.
  void reset() => _animateTo(Matrix4.identity());

  void _toggleZoom() {
    if (_zoomed) {
      reset();
      return;
    }
    const s = CallScreenShareStage.doubleTapScale;
    final m = Matrix4.diagonal3Values(s, s, 1)..setTranslationRaw(-_tapAt.dx * (s - 1), -_tapAt.dy * (s - 1), 0);
    _animateTo(m);
  }

  void _animateTo(Matrix4 target) {
    if (transform.value == target && !_anim.isAnimating) return;
    final duration = motionDurationOf(context, const Duration(milliseconds: 240));
    if (duration == Duration.zero) {
      _anim.stop();
      transform.value = target;
      return;
    }
    _tween = Matrix4Tween(
      begin: transform.value,
      end: target,
    ).animate(CurvedAnimation(parent: _anim, curve: Curves.easeOutCubic));
    _anim
      ..duration = duration
      ..forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final peer = widget.peer;
    final screen = peer.screen;
    final camera = peer.camera;
    final name = peer.name.isNotEmpty ? peer.name : l.callsSomeone;
    return LayoutBuilder(
      builder: (context, box) {
        final full = Offset.zero & box.biggest;
        final area = widget.padding.deflateRect(full);
        final narrow = area.width < 360 || area.height < 420;
        final pip = narrow ? CallSelfView.compactSize : const Size(96, 128);
        final pipShown = camera != null && area.width > pip.width + 120 && area.height > pip.height + 60;
        final captionMax = math.max(120.0, area.width - 24 - (pipShown ? pip.width + 12 : 0));
        return Stack(
          fit: StackFit.expand,
          children: [
            const ColoredBox(color: AppColors.callShade),
            if (screen != null && !area.isEmpty)
              Positioned.fromRect(
                rect: area,
                child: ClipRect(
                  child: GestureDetector(
                    onDoubleTapDown: (d) => _tapAt = d.localPosition,
                    onDoubleTap: _toggleZoom,
                    child: InteractiveViewer(
                      transformationController: transform,
                      minScale: 1,
                      maxScale: CallScreenShareStage.maxScale,
                      child: SizedBox(
                        width: area.width,
                        height: area.height,
                        child: Semantics(
                          image: true,
                          label: l.callQualitySharing(name),
                          child: CallVideoView(track: screen, fit: lk.VideoViewFit.contain),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            Positioned(
              left: area.left + 12,
              top: area.top + 10,
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: captionMax),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _Caption(text: l.callQualitySharing(name)),
                    if (_zoomed) ...[
                      const SizedBox(height: 6),
                      _ResetZoom(label: l.callQualityZoomReset, onTap: reset),
                    ],
                  ],
                ),
              ),
            ),
            if (pipShown)
              CallSelfView(
                key: ValueKey('share-cam-${peer.identity}'),
                track: camera,
                size: pip,
                initialCorner: Alignment.topRight,
                semanticLabel: l.callQualityCameraOf(name),
                onTap: widget.onCamera,
                area: area.deflate(10),
              ),
          ],
        );
      },
    );
  }
}

/// «X ekranini ko'rsatmoqda» — qorong'i shaffof kapsula, monitor belgisi.
class _Caption extends StatelessWidget {
  const _Caption({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    liveRegion: true,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.callShade.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.callOnDark.withValues(alpha: 0.14), width: 0.8),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 7, 12, 7),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.only(top: 1),
              child: ExcludeSemantics(child: Icon(AppIcons.monitorFill, size: 16, color: AppColors.callOnDark)),
            ),
            const SizedBox(width: 7),
            Flexible(
              child: Text(
                text,
                style: const TextStyle(
                  fontFamily: AppText.body,
                  fontSize: 13.5,
                  height: 1.3,
                  fontWeight: FontWeight.w600,
                  color: AppColors.callOnDark,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// «Asl o'lcham» — kattalashtirilgan ekranni qaytarish (bosiladigan joy 48 pt).
class _ResetZoom extends StatelessWidget {
  const _ResetZoom({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    child: InkResponse(
      onTap: onTap,
      radius: 26,
      splashFactory: NoSplash.splashFactory,
      highlightShape: BoxShape.rectangle,
      highlightColor: AppColors.callOnDark.withValues(alpha: 0.12),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          widthFactor: 1,
          heightFactor: 1,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.callShade.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.callOnDark.withValues(alpha: 0.14), width: 0.8),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              child: ExcludeSemantics(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(AppIcons.zoomOut, size: 16, color: AppColors.callOnDark),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        label,
                        style: const TextStyle(
                          fontFamily: AppText.body,
                          fontSize: 13,
                          height: 1.25,
                          fontWeight: FontWeight.w600,
                          color: AppColors.callOnDark,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
