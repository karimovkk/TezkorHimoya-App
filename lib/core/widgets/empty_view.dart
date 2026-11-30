import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/fade_slide_in.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_badge.dart';
import 'package:tezkor_himoya_app/core/widgets/state_motion.dart';

/// Bo'sh holat: katta jonli belgi ([IconBadge] — fonsiz, qalin, ma'nosiga mos
/// harakatlanadi: lupa qidiradi, yulduz chaqnaydi, qo'ng'iroqcha jiringlaydi…),
/// ixtiyoriy sarlavha, matn va tugma. Yumshoq paydo bo'ladi.
class EmptyView extends StatelessWidget {
  const EmptyView({super.key, this.message, this.icon = AppIcons.duoEmpty, this.action, this.title, this.motion});

  /// Belgi joyi (belgining o'zi ~63 pt; chetlari — harakat bezaklari uchun).
  static const badgeSize = 90.0;

  /// Belgi joyidan matngacha (belgining o'zidan ~21 pt).
  static const badgeGap = 8.0;

  final String? message;
  final IconData icon;
  final Widget? action;
  final String? title;

  /// Jadvaldagi harakat ma'noga zid bo'lsa (masalan, "bo'sh" holatdagi "✓"
  /// otilib chaqnamasin) — boshqasi.
  final StateMotion? motion;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final content = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconBadge(icon: icon, size: badgeSize, motion: motion),
        const SizedBox(height: badgeGap),
        if (title != null) ...[
          Text(title!, style: theme.textTheme.titleMedium, textAlign: TextAlign.center),
          const SizedBox(height: 6),
        ],
        Text(
          message ?? AppLocalizations.of(context).commonEmpty,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
        if (action != null) ...[const SizedBox(height: 20), action!],
      ],
    );
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: FadeSlideIn(child: content),
      ),
    );
  }
}
