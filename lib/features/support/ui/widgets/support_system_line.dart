import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';

import 'package:tezkor_himoya_app/features/support/data/models/support_message.dart';
import 'package:tezkor_himoya_app/features/support/logic/support_text.dart';

/// Tizim xabari (operator ulandi, suhbat yakunlandi va h.k.): markazdagi
/// kapsulada belgi, xira matn va vaqt.
class SupportSystemLine extends StatelessWidget {
  const SupportSystemLine({super.key, required this.message, required this.fallback});

  final SupportMessage message;

  /// Matn bo'lmasa ko'rsatiladigan nom (masalan, "Tizim").
  final String fallback;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    // Tizim xabari — backend matni, ilova yozuvida.
    final text = serverText(context, supportMaskPhones(message.content.trim()));
    final time = formatTime(message.createdAt);
    final dark = theme.brightness == Brightness.dark;
    final style = theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant, height: 1.35);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 2),
      child: Center(
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: dark ? cs.surfaceContainerHigh : cs.surfaceContainerHighest.withValues(alpha: 0.55),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            child: Text.rich(
              TextSpan(
                children: [
                  WidgetSpan(
                    alignment: PlaceholderAlignment.middle,
                    child: Padding(
                      padding: const EdgeInsetsDirectional.only(end: 6),
                      child: Icon(AppIcons.info, size: 15, color: cs.onSurfaceVariant),
                    ),
                  ),
                  TextSpan(text: text.isNotEmpty ? text : fallback),
                  if (time.isNotEmpty)
                    TextSpan(text: ' · $time', style: style?.copyWith(fontWeight: FontWeight.w500)),
                ],
              ),
              textAlign: TextAlign.center,
              style: style,
            ),
          ),
        ),
      ),
    );
  }
}
