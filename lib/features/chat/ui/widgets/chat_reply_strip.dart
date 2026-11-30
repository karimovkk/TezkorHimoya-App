import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';

/// Yozish maydoni ustida: qaysi xabarga javob yozilmoqda (chap chiziqli
/// och ko'k quti, yopish tugmasi bilan). [onTap] berilsa — bosilganda asl
/// xabarga o'tiladi (tasmada yoritiladi).
class ChatReplyStrip extends StatelessWidget {
  const ChatReplyStrip({super.key, required this.title, required this.text, required this.onCancel, this.onTap});

  final String title;
  final String text;
  final VoidCallback onCancel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final accent = dark ? cs.onPrimaryContainer : cs.primary;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: dark ? cs.primaryContainer : cs.primary.withValues(alpha: 0.07),
            border: BorderDirectional(start: BorderSide(color: cs.primary, width: 3)),
          ),
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(10, 0, 0, 0),
            child: Row(
              children: [
                Icon(AppIcons.reply, size: 18, color: accent),
                const SizedBox(width: 10),
                Expanded(
                  child: Semantics(
                    button: onTap != null,
                    hint: onTap == null ? null : l.chatToolsQuoteOpen,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: onTap,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 48),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Ism "…" bilan kesilmaydi — kerak bo'lsa ikkinchi qatorga o'tadi.
                            Text(
                              title,
                              style: theme.textTheme.labelMedium?.copyWith(color: accent, fontWeight: FontWeight.w700),
                            ),
                            Text(
                              text,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                IconButton(
                  tooltip: l.chatReplyCancel,
                  onPressed: onCancel,
                  icon: Icon(AppIcons.close, size: 18, color: cs.onSurfaceVariant),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
