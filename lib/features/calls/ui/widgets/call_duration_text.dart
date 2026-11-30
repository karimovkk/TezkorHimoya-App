import 'dart:async';

import 'package:material_ui/material_ui.dart';

/// Qo'ng'iroq davomiyligi: "03:21", soatdan oshsa "1:02:05".
String callClock(Duration d) {
  final s = d.isNegative ? 0 : d.inSeconds;
  final h = s ~/ 3600;
  final m = (s ~/ 60) % 60;
  final r = s % 60;
  String two(int v) => v.toString().padLeft(2, '0');
  return h > 0 ? '$h:${two(m)}:${two(r)}' : '${two(m)}:${two(r)}';
}

/// Qo'ng'iroq davomiyligi ([startedAt] dan beri), har soniyada yangilanadi.
/// [format] — vaqt matni ichida (masalan "Qo'ng'iroqqa qaytish · 03:12").
/// Raqamlar bir xil enli — vaqt yurganda matn "titramaydi".
class CallDurationText extends StatefulWidget {
  const CallDurationText({super.key, required this.startedAt, this.style, this.format, this.textAlign});

  final DateTime startedAt;
  final TextStyle? style;
  final String Function(String time)? format;
  final TextAlign? textAlign;

  @override
  State<CallDurationText> createState() => _CallDurationTextState();
}

class _CallDurationTextState extends State<CallDurationText> {
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final time = callClock(DateTime.now().difference(widget.startedAt));
    final format = widget.format;
    return Text(
      format == null ? time : format(time),
      textAlign: widget.textAlign,
      style: (widget.style ?? const TextStyle()).copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
    );
  }
}
