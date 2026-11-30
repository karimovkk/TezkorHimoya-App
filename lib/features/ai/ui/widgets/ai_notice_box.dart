import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_colors.dart';

/// Ohangli xabarnoma qutisi (xato, mehmon limiti): yumaloq fon, chapda belgi.
class AiNoticeBox extends StatelessWidget {
  const AiNoticeBox({super.key, required this.icon, required this.child, this.tone = AppTone.neutral});

  final IconData icon;
  final Widget child;
  final AppTone tone;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (background, foreground) = tone.colors(theme.colorScheme);
    return DecoratedBox(
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(18)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 1),
              child: Icon(icon, size: 20, color: foreground),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: DefaultTextStyle.merge(
                style: theme.textTheme.bodyMedium?.copyWith(color: foreground, height: 1.4),
                child: child,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
