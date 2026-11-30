import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';

/// "Sun'iy intellekt yaratgan · Yuridik maslahat emas" belgisi — faqat
/// haqiqiy javob ostida (xato yoki "topilmadi" xabarnomasida emas).
class AiLabelView extends StatelessWidget {
  const AiLabelView({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Icon(AppIcons.ai, size: 15, color: muted),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text.rich(
            TextSpan(children: [
              TextSpan(text: l.aiLabelBadge, style: const TextStyle(fontWeight: FontWeight.w600)),
              TextSpan(text: ' · ${l.aiLabelText}'),
            ]),
            style: theme.textTheme.bodySmall?.copyWith(color: muted, fontSize: 11.5, height: 1.4),
          ),
        ),
      ],
    );
  }
}
