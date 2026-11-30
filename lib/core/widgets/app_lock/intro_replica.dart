import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_theme.dart';
import 'package:tezkor_himoya_app/core/widgets/app_logo.dart';

/// Kirish animatsiyasining oxirgi kadri (oq fon, 132 pt qalqon, ostida
/// "Tezkor Himoya" yozuvi) — splash bilan aynan bir xil joyda. Ilova qulf
/// bilan ochilganda splash shu nusxaga almashadi va undan qulf paneli
/// "ochiladi" (M10) — sakrash yo'q.
class IntroReplica extends StatelessWidget {
  const IntroReplica({super.key});

  static const markHeight = 132.0;

  /// Splash'dagi kabi: qalqon ostida 0,2·h oraliq va 0,21·h yozuv.
  static const gap = markHeight * 0.2;
  static const wordHeight = markHeight * 0.21;

  @override
  Widget build(BuildContext context) => Theme(
    data: AppTheme.light(),
    child: const ColoredBox(
      color: AppColors.introBackground,
      child: SafeArea(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppLogo(height: markHeight),
              SizedBox(height: gap),
              AppLogo.wordmark(height: wordHeight),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Splash'dagi qalqon joyi: 118,6 × 132 pt, xavfsiz maydon o'rtasidan
/// (132 + 26,4 + 27,72) / 2 − 66 = 27,06 pt yuqorida.
Rect introMarkRect(MediaQueryData mq) {
  const h = IntroReplica.markHeight;
  const w = h * 460 / 512;
  const lift = (h + IntroReplica.gap + IntroReplica.wordHeight) / 2 - h / 2;
  final safeTop = mq.padding.top;
  final safeH = mq.size.height - mq.padding.top - mq.padding.bottom;
  final cy = safeTop + safeH / 2 - lift;
  return Rect.fromCenter(center: Offset(mq.size.width / 2, cy), width: w, height: h);
}
