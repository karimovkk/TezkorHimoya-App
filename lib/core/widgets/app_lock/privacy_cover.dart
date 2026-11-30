import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/widgets/app_lock/lock_mark.dart';
import 'package:tezkor_himoya_app/core/widgets/app_lock/pin_panel.dart';

/// Maxfiylik pardasi va native parda (iOS) belgisining joyi: 56 pt,
/// gorizontal o'rtada, xavfsiz balandlikning 42 % ida. Fondan qaytganda belgi
/// shu joydan qulf panelidagi o'rniga suzib boradi (M11).
Rect coverMarkRect(MediaQueryData mq) {
  const h = PrivacyCover.markHeight;
  const w = h * LockMark.aspect;
  final safeTop = mq.padding.top;
  final safeH = mq.size.height - mq.padding.top - mq.padding.bottom;
  final cy = safeTop + 0.42 * safeH;
  return Rect.fromCenter(center: Offset(mq.size.width / 2, cy), width: w, height: h);
}

/// Ilovalar almashtirgichi uchun parda: panel gradienti, suv belgisi va
/// o'rtada belgi. Matn va tugmalar yo'q (hech qanday ma'lumot ko'rinmaydi).
class PrivacyCover extends StatelessWidget {
  const PrivacyCover({super.key});

  static const markHeight = 56.0;

  @override
  Widget build(BuildContext context) {
    final rect = coverMarkRect(MediaQuery.of(context));
    return LockPanelBackground(
      child: Stack(
        children: [
          Positioned.fromRect(
            rect: rect,
            child: const LockMark(height: markHeight),
          ),
        ],
      ),
    );
  }
}
