import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';

import 'chat_labels.dart';

/// Suhbatdosh avatari: brend gradientli doira ichida ism bosh harflari
/// (guruh yoki ismi noma'lum — belgi). [badge] — o'ng pastdagi kichik holat
/// belgisi (yopilgan chat — qulf, Tezkor advokat — chaqmoq).
class ChatAvatar extends StatelessWidget {
  const ChatAvatar({super.key, required this.name, this.group = false, this.radius = 22, this.badge, this.badgeColor});

  final String name;
  final bool group;
  final double radius;
  final IconData? badge;

  /// Belgi rangi (standart: `onSurfaceVariant`).
  final Color? badgeColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final size = radius * 2;
    final initials = initialsOf(name);
    final core = Container(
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
      child: group || initials.isEmpty
          ? Icon(group ? AppIcons.group : AppIcons.lock, size: size * 0.44, color: cs.onPrimary)
          : Text(
              initials,
              style: theme.textTheme.titleSmall?.copyWith(
                color: cs.onPrimary,
                fontWeight: FontWeight.w700,
                fontSize: size * 0.34,
                height: 1,
              ),
            ),
    );
    final icon = badge;
    if (icon == null) return core;
    final dot = size * 0.42;
    return SizedBox.square(
      dimension: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          core,
          PositionedDirectional(
            end: -2,
            bottom: -2,
            child: Container(
              width: dot,
              height: dot,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: theme.brightness == Brightness.dark ? cs.surfaceContainerHigh : cs.surface,
                border: Border.all(color: theme.brightness == Brightness.dark ? cs.surfaceContainerLow : cs.surface, width: 2),
              ),
              child: Icon(icon, size: dot * 0.62, color: badgeColor ?? cs.onSurfaceVariant),
            ),
          ),
        ],
      ),
    );
  }
}
