import 'dart:async';

import 'package:material_ui/material_ui.dart';

/// Ko'rinib turgan bo'lim yoki sahifa uchun davriy yangilash: har [every] da
/// [onTick] — faqat [active] bo'lsa (kutilayotgan so'rov bor), vidjet
/// ko'rinib turganda (`TickerMode` yoqiq: tab yashirin emas, ustida sahifa
/// yo'q) va ilova oldinda bo'lsa. Kutilayotgan qolmasa — to'xtaydi.
class DocRequestsPoller extends StatefulWidget {
  const DocRequestsPoller({
    super.key,
    required this.active,
    required this.onTick,
    required this.child,
    this.every = const Duration(seconds: 15),
  });

  final bool active;
  final VoidCallback onTick;
  final Widget child;
  final Duration every;

  @override
  State<DocRequestsPoller> createState() => _DocRequestsPollerState();
}

class _DocRequestsPollerState extends State<DocRequestsPoller> with WidgetsBindingObserver {
  Timer? _timer;
  bool _shown = true;
  bool _resumed = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final s = WidgetsBinding.instance.lifecycleState;
    _resumed = s == null || s == AppLifecycleState.resumed;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _shown = TickerMode.valuesOf(context).enabled;
    _sync();
  }

  @override
  void didUpdateWidget(DocRequestsPoller old) {
    super.didUpdateWidget(old);
    if (old.active != widget.active || old.every != widget.every) _sync(restart: old.every != widget.every);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _resumed = state == AppLifecycleState.resumed;
    _sync();
  }

  void _sync({bool restart = false}) {
    final run = widget.active && _shown && _resumed;
    if (!run || restart) {
      _timer?.cancel();
      _timer = null;
    }
    if (run && _timer == null) {
      _timer = Timer.periodic(widget.every, (_) {
        if (mounted) widget.onTick();
      });
    }
  }

  /// Testlar uchun: taymer ishlayaptimi.
  @visibleForTesting
  bool get debugRunning => _timer?.isActive ?? false;

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
