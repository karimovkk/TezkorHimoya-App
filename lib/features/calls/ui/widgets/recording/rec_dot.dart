import 'dart:async';

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';

/// "Yozib olinmoqda" qizil nuqtasi — qo'ng'iroq palitrasidagi yozib olish
/// qizili (`AppColors.callMissed`, prototip `call_v1` dagi "● Yozib
/// olinmoqda"); qo'ng'iroqdagi qizil istisnolardan biri.
///
/// Miltillaydi: 0,7 s to'liq, 0,3 s xira — animatsiyasiz, soniyasiga ikki
/// kadr (soatlab yozuvda telefon qizimasin). "Harakatni kamaytirish"da,
/// ko'rinmaganda (ustida sahifa, `TickerMode`) — tinch.
class RecDot extends StatefulWidget {
  const RecDot({super.key, this.size = 8, this.semanticLabel});

  final double size;

  /// Ekran o'quvchi uchun (ism yonidagi nuqta — "Yozib olinmoqda").
  final String? semanticLabel;

  static const on = Duration(milliseconds: 700);
  static const off = Duration(milliseconds: 300);

  @override
  State<RecDot> createState() => _RecDotState();
}

class _RecDotState extends State<RecDot> {
  Timer? _timer;
  bool _dim = false;
  bool _reduce = false;
  ValueListenable<TickerModeData>? _mode;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduce = reduceMotionOf(context);
    final next = TickerMode.getValuesNotifier(context);
    if (!identical(next, _mode)) {
      _mode?.removeListener(_sync);
      _mode = next..addListener(_sync);
    }
    _sync();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _mode?.removeListener(_sync);
    super.dispose();
  }

  void _sync() {
    final want = mounted && !_reduce && (_mode?.value.enabled ?? true);
    if (want == (_timer != null)) return;
    _timer?.cancel();
    _timer = null;
    if (!want) {
      if (_dim && mounted) setState(() => _dim = false);
      return;
    }
    _schedule();
  }

  void _schedule() {
    _timer = Timer(_dim ? RecDot.off : RecDot.on, () {
      if (!mounted) return;
      setState(() => _dim = !_dim);
      _schedule();
    });
  }

  @override
  Widget build(BuildContext context) {
    final dot = Opacity(
      opacity: _dim ? 0.35 : 1,
      child: SizedBox.square(
        dimension: widget.size,
        child: DecoratedBox(
          decoration: const BoxDecoration(color: AppColors.callMissed, shape: BoxShape.circle),
        ),
      ),
    );
    final label = widget.semanticLabel;
    return label == null ? ExcludeSemantics(child: dot) : Semantics(label: label, child: dot);
  }
}
