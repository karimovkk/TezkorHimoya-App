import 'dart:async';

import 'package:material_ui/material_ui.dart';

/// [until] gacha qolgan butun soniyalar (yuqoriga yaxlitlangan), o'tgan bo'lsa 0.
int secondsLeft(DateTime? until, DateTime now) {
  if (until == null) return 0;
  final ms = until.difference(now).inMilliseconds;
  return ms <= 0 ? 0 : (ms / 1000).ceil();
}

/// Har soniyada qayta chiziladi (OTP muddati, blok va qayta yuborish
/// taymerlari uchun). [builder] joriy vaqtni oladi.
class TickerBuilder extends StatefulWidget {
  const TickerBuilder({super.key, required this.builder});

  final Widget Function(BuildContext context, DateTime now) builder;

  @override
  State<TickerBuilder> createState() => _TickerBuilderState();
}

class _TickerBuilderState extends State<TickerBuilder> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, DateTime.now());
}
