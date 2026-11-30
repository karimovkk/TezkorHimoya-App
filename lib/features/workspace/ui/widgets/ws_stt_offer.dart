import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_tile.dart';
import 'package:tezkor_himoya_app/core/widgets/inline_action.dart';

/// Yozuvlar yuklangach taklif (MOBILE STT §6 "upload, then offer Convert to
/// text"): "Yozuvlar yuklandi", nechtasini matnga o'girish mumkinligi,
/// "Matnga o'girish" va yopish (×, 48 pt).
class WsSttOffer extends StatelessWidget {
  const WsSttOffer({super.key, required this.count, required this.onConvert, required this.onClose});

  final int count;
  final VoidCallback onConvert;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return AppCard(
      padding: const EdgeInsets.fromLTRB(12, 10, 4, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const IconTile(icon: AppIcons.chatText, size: 40),
              const SizedBox(width: 12),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: MergeSemantics(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        FitText(
                          l.workspaceSttOfferTitle,
                          style: theme.textTheme.titleSmall!.copyWith(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          l.workspaceSttOfferText(count),
                          style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant, height: 1.35),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              IconButton(
                key: const ValueKey('ws-stt-offer-close'),
                tooltip: l.commonClose,
                onPressed: onClose,
                icon: Icon(AppIcons.close, color: cs.onSurfaceVariant),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 8),
            child: InlineAction(
              key: const ValueKey('ws-stt-offer-convert'),
              label: l.workspaceSttConvert,
              icon: AppIcons.chatText,
              expand: true,
              onPressed: onConvert,
            ),
          ),
        ],
      ),
    );
  }
}
