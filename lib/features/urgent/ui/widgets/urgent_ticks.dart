import 'dart:async';

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:material_ui/material_ui.dart';

/// Har soniyalik soat (kutish vaqti, qo'ng'iroq vaqti, baholashgacha qolgan
/// vaqt): faqat kerak bo'lsa ([ticking]) va vidjet ko'rinib turganda har
/// soniyada qayta quradi. Ko'rinmay qolsa (ustida boshqa sahifa — masalan,
/// qo'ng'iroq oynasi; boshqa tab) — soat to'xtaydi; qaytganda darhol bir marta
/// to'g'ri vaqt chiziladi. [ticking] false bo'lishi bilan oxirgi marta
/// quradi va to'xtaydi.
///
/// Holat o'zgarganda (`didUpdateWidget`) [syncTicks] chaqiriladi.
mixin UrgentTicks<T extends StatefulWidget> on State<T> {
  Timer? _tick;
  ValueListenable<TickerModeData>? _mode;

  /// Soat kerakmi (masalan, muddat hali o'tmagan, vaqt ma'lum).
  bool get ticking;

  bool get _visible => _mode?.value.enabled ?? true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final next = TickerMode.getValuesNotifier(context);
    if (!identical(next, _mode)) {
      _mode?.removeListener(_onMode);
      _mode = next..addListener(_onMode);
    }
    syncTicks();
  }

  /// Ko'rinmay qolsa soat to'xtaydi; qaytganda darhol yangilanadi.
  void _onMode() {
    syncTicks();
    if (_visible && mounted) setState(() {});
  }

  /// Soatni holatga moslaydi (kerak va ko'rinib turibdi — yuradi).
  void syncTicks() {
    final run = _visible && ticking;
    if (run && _tick == null) {
      _tick = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        setState(() {});
        if (!ticking) _stopTicks();
      });
    } else if (!run) {
      _stopTicks();
    }
  }

  void _stopTicks() {
    _tick?.cancel();
    _tick = null;
  }

  @override
  void dispose() {
    _stopTicks();
    _mode?.removeListener(_onMode);
    super.dispose();
  }
}
