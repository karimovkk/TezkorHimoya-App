import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';

/// Ohangli xabar bloki (xato, ogohlantirish, ma'lumot): belgi, ixtiyoriy
/// sarlavha, matn va ostida ixtiyoriy tugma ([child]).
class NoticeBanner extends StatelessWidget {
  const NoticeBanner({
    super.key,
    required this.text,
    this.title,
    this.tone = AppTone.info,
    this.icon = AppIcons.info,
    this.child,
  });

  final String text;
  final String? title;
  final AppTone tone;
  final IconData icon;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (bg, fg) = tone.colors(theme.colorScheme);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(16)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: fg),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (title != null) ...[
                  Text(
                    title!,
                    style: theme.textTheme.titleSmall?.copyWith(color: fg, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 3),
                ],
                Text(text, style: theme.textTheme.bodyMedium?.copyWith(color: fg, height: 1.4)),
                if (child != null) ...[const SizedBox(height: 12), child!],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
