import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/widgets/case_countdown.dart';

/// [CaseCountdown], [onExpired] esa faqat ko'ringanda (yoki yangi muddat
/// kelganda) hali oldinda turgan muddat uchun — ko'z oldida tugaganda bir
/// marta. Ochilganda o'tib bo'lgan muddat qayta o'qish so'ramaydi (ro'yxat
/// va sahifa qayta qurilganda so'rovlar to'lqini yo'q).
///
/// `CaseCountdown.skipPastExpiry` ning o'rnida: u yerdagi `late` maydon
/// (`_seenLive`) birinchi o'qilganda — muddat o'tgandan keyin — hisoblanadi,
/// shuning uchun "jonli" ko'ringan muddat uchun ham [onExpired] chaqirilmay
/// qoladi (core tuzatishi — natijadagi handoff). Bu yerda "jonli" holat
/// ko'ringan paytda yoziladi.
class LiveCountdown extends StatefulWidget {
  const LiveCountdown({super.key, required this.until, required this.builder, this.onExpired, this.warnBelow});

  final DateTime until;
  final Widget Function(BuildContext context, Duration left) builder;
  final VoidCallback? onExpired;
  final Duration? warnBelow;

  @override
  State<LiveCountdown> createState() => _LiveCountdownState();
}

class _LiveCountdownState extends State<LiveCountdown> {
  /// Muddat ko'ringanda hali oldinda edi.
  late bool _live;

  bool _ahead(DateTime until) => until.difference(DateTime.now().toUtc()) > Duration.zero;

  @override
  void initState() {
    super.initState();
    _live = _ahead(widget.until);
  }

  @override
  void didUpdateWidget(LiveCountdown oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.until.isAtSameMomentAs(widget.until)) _live = _ahead(widget.until);
  }

  @override
  Widget build(BuildContext context) => CaseCountdown(
    until: widget.until,
    warnBelow: widget.warnBelow,
    onExpired: _live ? widget.onExpired : null,
    builder: widget.builder,
  );
}
