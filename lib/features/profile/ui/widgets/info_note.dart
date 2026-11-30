import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';

/// Yumshoq rangli izoh qutisi (maslahat, ogohlantirish): chapda belgi,
/// yonida matn. Rang — [tone] ohangidan.
class InfoNote extends StatelessWidget {
  const InfoNote({super.key, required this.text, this.icon = AppIcons.info, this.tone = AppTone.info});

  final String text;
  final IconData icon;
  final AppTone tone;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (bg, fg) = tone.colors(theme.colorScheme);
    return DecoratedBox(
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 20, color: fg),
            const SizedBox(width: 10),
            Expanded(
              child: Text(text, style: theme.textTheme.bodySmall?.copyWith(color: fg, height: 1.4)),
            ),
          ],
        ),
      ),
    );
  }
}
