import 'dart:async';

import 'package:material_ui/material_ui.dart';

/// Har soniyada qayta quriladigan joy (o'tgan vaqt, masalan uchrashuv
/// davomiyligi). Ko'rinmasa (boshqa tab, ustida sahifa — `TickerMode`) va
/// ilova fonda bo'lsa taymer to'xtaydi; qaytganda darhol yangilanadi.
class CaseTicker extends StatefulWidget {
  const CaseTicker({super.key, required this.builder});

  /// [now] — hozirgi vaqt (UTC).
  final Widget Function(BuildContext context, DateTime now) builder;

  @override
  State<CaseTicker> createState() => _CaseTickerState();
}

class _CaseTickerState extends State<CaseTicker> with WidgetsBindingObserver {
  Timer? _timer;
  bool _visible = true;

  bool get _foreground {
    final s = WidgetsBinding.instance.lifecycleState;
    return s == null || s == AppLifecycleState.resumed || s == AppLifecycleState.inactive;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _visible = TickerMode.valuesOf(context).enabled;
    _sync();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) => _sync();

  void _sync() {
    final run = _visible && _foreground;
    if (run && _timer == null) {
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() {});
      });
    } else if (!run) {
      _timer?.cancel();
      _timer = null;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, DateTime.now().toUtc());
}
