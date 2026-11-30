import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/features/calls/logic/modules/call_clock.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/call_duration_text.dart';

/// Vaqti cheklangan uchrashuvda qolgan vaqt: "Qoldi 12:34" (2 daqiqa va
/// undan kam qolganda — qizil), pauzada — muzlagan "To'xtatildi · 04:10".
///
/// Har soniyada faqat shu matn qayta chiziladi; pauzada va vaqt tugaganda
/// soat to'xtaydi (kadr so'ralmaydi). Raqamlar bir xil enli.
class CallTimeLeftText extends ConsumerStatefulWidget {
  const CallTimeLeftText({super.key, required this.clock, this.style, this.textAlign});

  final CallClock clock;
  final TextStyle? style;
  final TextAlign? textAlign;

  /// "Qoldi 12:34" yoki "To'xtatildi · 04:10" ([now] dagi).
  static String label(AppLocalizations l, CallClock clock, DateTime now) {
    final time = callClock(Duration(seconds: clock.secondsLeft(now)));
    return clock.paused ? l.callRoomPausedTime(time) : l.callRoomTimeLeft(time);
  }

  @override
  ConsumerState<CallTimeLeftText> createState() => _CallTimeLeftTextState();
}

class _CallTimeLeftTextState extends ConsumerState<CallTimeLeftText> {
  Timer? _tick;

  DateTime _now() => ref.read(callRoomNowProvider)();

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(CallTimeLeftText old) {
    super.didUpdateWidget(old);
    if (old.clock != widget.clock) _sync();
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  /// Soat faqat vaqt yurayotganda ishlaydi.
  void _sync() {
    final c = widget.clock;
    final running = c.timed && !c.paused && c.secondsLeft(_now()) > 0;
    if (!running) {
      _tick?.cancel();
      _tick = null;
      return;
    }
    _tick ??= Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {});
      if (widget.clock.secondsLeft(_now()) <= 0) {
        _tick?.cancel();
        _tick = null;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final now = _now();
    final c = widget.clock;
    final base = (widget.style ?? DefaultTextStyle.of(context).style).copyWith(
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    final low = c.lowAt(now);
    return Text(
      CallTimeLeftText.label(l, c, now),
      textAlign: widget.textAlign,
      style: low ? base.copyWith(color: AppColors.callMissed, fontWeight: FontWeight.w600) : base,
    );
  }
}
