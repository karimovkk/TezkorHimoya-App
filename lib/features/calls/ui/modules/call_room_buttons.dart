import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/theme/app_text.dart';

/// "Yana" — qo'ng'iroq ekranining yuqori chap burchagidagi tugma (audio
/// ko'rinishda; video ko'rinishda — "Kichraytirish" ostida): 44 pt shisha
/// doira, oq "⋯", bosiladigan joy 48 pt. Ishtirokchilar, taklif, pauza,
/// uzaytirish va tugatish shu oynada.
class CallMoreButton extends StatelessWidget {
  const CallMoreButton({
    super.key,
    required this.label,
    required this.onTap,
    this.onVideo = false,
    this.tooltip = true,
  });

  final String label;
  final VoidCallback? onTap;

  /// Video kadri ustida: doira qorong'i shaffof (yorug' kadrda ham ko'rinadi).
  final bool onVideo;

  /// false — sahifa (Overlay) yo'q joyda.
  final bool tooltip;

  static const circle = 44.0;
  static const target = 48.0;

  @override
  Widget build(BuildContext context) {
    final bg = onVideo ? AppColors.callShade.withValues(alpha: 0.32) : AppColors.callGlass;
    final button = Semantics(
      button: true,
      enabled: onTap != null,
      label: label,
      excludeSemantics: true,
      child: Opacity(
        opacity: onTap == null ? 0.45 : 1,
        child: SizedBox.square(
          dimension: target,
          child: Material(
            type: MaterialType.transparency,
            shape: const CircleBorder(),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              customBorder: const CircleBorder(),
              child: Center(
                child: Container(
                  width: circle,
                  height: circle,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: bg),
                  child: const Icon(AppIcons.more, size: 24, color: AppColors.callOnDark),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    return tooltip ? Tooltip(message: label, child: button) : button;
  }
}

/// O'qilmaganlar soni (ko'k kapsula, oq raqam; 9 dan ko'p — "9+").
class CallCountBadge extends StatelessWidget {
  const CallCountBadge({super.key, required this.count, this.size = 18});

  final int count;
  final double size;

  /// Ko'rsatiladigan matn.
  static String label(int count) => count > 9 ? '9+' : '$count';

  @override
  Widget build(BuildContext context) {
    if (count <= 0) return const SizedBox.shrink();
    return ExcludeSemantics(
      child: Container(
        constraints: BoxConstraints(minWidth: size, minHeight: size),
        padding: EdgeInsets.symmetric(horizontal: size * 0.28),
        decoration: BoxDecoration(
          color: AppColors.dark.primary,
          borderRadius: BorderRadius.circular(size / 2),
          border: Border.all(color: AppColors.callShade.withValues(alpha: 0.6), width: 1.5),
        ),
        alignment: Alignment.center,
        child: Text(
          label(count),
          textScaler: TextScaler.noScaling,
          style: TextStyle(
            fontFamily: AppText.display,
            fontSize: size * 0.62,
            height: 1.1,
            fontWeight: FontWeight.w700,
            color: AppColors.callOnDark,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ),
    );
  }
}

/// Belgi va burchagida son (doira tugma ichida — "Chat" tugmasi).
class CallBadgedIcon extends StatelessWidget {
  const CallBadgedIcon({super.key, required this.icon, required this.count, required this.size, this.color});

  final IconData icon;
  final int count;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: Icon(icon, size: size, color: color ?? IconTheme.of(context).color),
        ),
        if (count > 0)
          Positioned(
            top: -size * 0.32,
            right: -size * 0.42,
            child: CallCountBadge(count: count, size: (size * 0.62).clamp(16.0, 20.0)),
          ),
      ],
    ),
  );
}
