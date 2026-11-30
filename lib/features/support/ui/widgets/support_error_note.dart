import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';

/// Yuborish xatosi (forma yoki yozish qatori ostida): qizil ohangli quti.
class SupportErrorNote extends StatelessWidget {
  const SupportErrorNote({super.key, required this.text, this.onClose});

  final String text;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (bg, fg) = AppTone.danger.colors(theme.colorScheme);
    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.fromLTRB(12, 10, onClose == null ? 12 : 4, 10),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(14)),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 1),
              child: Icon(AppIcons.warning, size: 18, color: fg),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(text, style: theme.textTheme.bodySmall?.copyWith(color: fg, height: 1.35)),
            ),
            if (onClose != null)
              IconButton(
                tooltip: AppLocalizations.of(context).commonClose,
                onPressed: onClose,
                icon: Icon(AppIcons.close, size: 16, color: fg),
              ),
          ],
        ),
      ),
    );
  }
}
