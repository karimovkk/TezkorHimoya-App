import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';

/// AI avatari: brend gradientli doira ichida "uchqun" belgisi (suhbat
/// sarlavhasi va javob ustida).
class AiAvatar extends StatelessWidget {
  const AiAvatar({super.key, this.size = 28});

  final double size;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: AppColors.avatarGradient(cs),
        ),
      ),
      child: Icon(AppIcons.aiFill, size: size * 0.52, color: cs.onPrimary),
    );
  }
}
