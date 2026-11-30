import 'dart:async';

import 'package:material_ui/material_ui.dart';

/// Har soniyada qayta chiziladi (taymerlar uchun): [builder] joriy vaqtni oladi.
/// [active] false bo'lsa taymer to'xtaydi.
class TickingBuilder extends StatefulWidget {
  const TickingBuilder({super.key, required this.builder, this.active = true});

  final Widget Function(BuildContext context, DateTime now) builder;
  final bool active;

  @override
  State<TickingBuilder> createState() => _TickingBuilderState();
}

class _TickingBuilderState extends State<TickingBuilder> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(TickingBuilder oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.active != widget.active) _sync();
  }

  void _sync() {
    _timer?.cancel();
    _timer = widget.active
        ? Timer.periodic(const Duration(seconds: 1), (_) {
            if (mounted) setState(() {});
          })
        : null;
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, DateTime.now());
}
