import 'package:livekit_client/livekit_client.dart' as lk;
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/call_peer_tile.dart';

/// O'z kamerangiz — FaceTime'dagidek kichik oyna (tasdiqlangan prototip
/// `call_v1`): burchaklari yumaloq, oq hoshiya va soya. Barmoq bilan
/// suriladi; qo'yib yuborilganda eng yaqin burchakka yopishadi (tez otilsa —
/// o'sha tomonga). Avvalgi qotirilgan 96×128 oyna o'rnida.
///
/// Ota `Stack` ichida ishlatiladi: [area] — oyna joylashishi mumkin bo'lgan
/// to'rtburchak (Stack koordinatalarida; tepadagi sarlavha va pastdagi panel
/// chiqarib tashlangan). "Harakatni kamaytirish"da burchakka sakraydi.
///
/// Ekran ulashish sahnasida xuddi shu oyna — ulashuvchining kamerasi
/// (2026-11-23): [semanticLabel] (bo'lmasa "Siz"), [initialCorner] (o'z
/// kamerangiz o'ng pastda, ulashuvchiniki — o'ng tepada, bir-birini
/// yopmasin) va [onTap] (bosilsa — kamerasi katta).
class CallSelfView extends StatefulWidget {
  const CallSelfView({
    super.key,
    required this.track,
    required this.area,
    this.size = defaultSize,
    this.semanticLabel,
    this.initialCorner = Alignment.bottomRight,
    this.onTap,
  });

  final lk.VideoTrack track;
  final Rect area;
  final Size size;
  final String? semanticLabel;
  final Alignment initialCorner;
  final VoidCallback? onTap;

  static const defaultSize = Size(106, 142);
  static const compactSize = Size(88, 118);

  /// Otilganda tezlik shuncha vaqt "davom etadi" deb hisoblanadi.
  static const _fling = 0.15;

  @override
  State<CallSelfView> createState() => CallSelfViewState();
}

/// Holat — burchak testlarda tekshiriladi.
class CallSelfViewState extends State<CallSelfView> {
  /// Boshlang'ich joy — o'ng past (prototipdagidek, panel ustida).
  late Alignment corner = widget.initialCorner;

  /// Surilayotgan paytdagi chap-yuqori nuqta (null — burchakda).
  Offset? _drag;

  Offset _cornerOffset(Alignment c) {
    final a = widget.area;
    final s = widget.size;
    return Offset(c.x < 0 ? a.left : a.right - s.width, c.y < 0 ? a.top : a.bottom - s.height);
  }

  Offset _clamp(Offset o) {
    final a = widget.area;
    final s = widget.size;
    final maxX = a.right - s.width;
    final maxY = a.bottom - s.height;
    return Offset(maxX < a.left ? a.left : o.dx.clamp(a.left, maxX), maxY < a.top ? a.top : o.dy.clamp(a.top, maxY));
  }

  void _start(DragStartDetails _) => setState(() => _drag = _cornerOffset(corner));

  void _update(DragUpdateDetails d) {
    final at = _drag;
    if (at == null) return;
    setState(() => _drag = _clamp(at + d.delta));
  }

  void _end(DragEndDetails d) {
    final at = _drag;
    if (at == null) return;
    final v = d.velocity.pixelsPerSecond * CallSelfView._fling;
    final center = at + widget.size.center(Offset.zero) + v;
    final mid = widget.area.center;
    setState(() {
      corner = Alignment(center.dx < mid.dx ? -1 : 1, center.dy < mid.dy ? -1 : 1);
      _drag = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final at = _drag ?? _cornerOffset(corner);
    final dragging = _drag != null;
    final radius = BorderRadius.circular(20);
    return AnimatedPositioned(
      left: at.dx,
      top: at.dy,
      width: widget.size.width,
      height: widget.size.height,
      duration: dragging ? Duration.zero : motionDurationOf(context, const Duration(milliseconds: 280)),
      curve: Curves.easeOutCubic,
      child: Semantics(
        image: widget.onTap == null,
        button: widget.onTap != null,
        label: widget.semanticLabel ?? AppLocalizations.of(context).callsYou,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          onPanStart: _start,
          onPanUpdate: _update,
          onPanEnd: _end,
          onPanCancel: () => _end(DragEndDetails()),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: radius,
              boxShadow: [
                BoxShadow(
                  color: AppColors.callShade.withValues(alpha: 0.35),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: radius,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  const ColoredBox(color: AppColors.callShade),
                  CallVideoView(track: widget.track),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: radius,
                      border: Border.all(color: AppColors.callOnDark.withValues(alpha: 0.28)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
