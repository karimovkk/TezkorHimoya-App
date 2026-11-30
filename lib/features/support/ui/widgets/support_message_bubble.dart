import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';

import 'package:tezkor_himoya_app/features/support/data/models/support_attachment.dart';
import 'package:tezkor_himoya_app/features/support/data/models/support_message.dart';
import 'package:tezkor_himoya_app/features/support/logic/support_text.dart';

/// Bitta xabar pufakchasi. Meniki — o'ngda, brend ko'k; operatorniki —
/// chapda, oq (ustida ism va rol). Bir odamning ketma-ket xabarlari
/// ([joinsPrev]) bir-biriga yaqin turadi. Boshqalarning xabaridagi telefon
/// raqamlari yashiriladi.
class SupportMessageBubble extends StatelessWidget {
  const SupportMessageBubble({
    super.key,
    required this.message,
    required this.mine,
    this.senderLabel,
    this.joinsPrev = false,
    this.onOpenFile,
  });

  final SupportMessage message;
  final bool mine;

  /// Guruh boshidagi "Ism · Rol" (null — ko'rsatilmaydi).
  final String? senderLabel;
  final bool joinsPrev;
  final ValueChanged<SupportAttachment>? onOpenFile;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final m = message;
    // Meniki — asosiy tugma rangida (temadan): yorug' temada `primary`,
    // qorong'i temada ham oq matn kontrasti ≥ 4.5:1 (qorong'i `primary` da 4.1:1).
    final fill = theme.filledButtonTheme.style?.backgroundColor?.resolve(const <WidgetState>{}) ?? cs.primary;
    final bg = mine ? fill : (dark ? cs.surfaceContainerHigh : cs.surface);
    final fg = mine ? cs.onPrimary : cs.onSurface;
    final muted = mine ? cs.onPrimary.withValues(alpha: 0.75) : cs.onSurfaceVariant;
    final maxWidth = math.min(MediaQuery.sizeOf(context).width * 0.78, 440.0);
    const big = Radius.circular(18);
    const small = Radius.circular(6);
    final shape = mine
        ? BorderRadiusDirectional.only(
            topStart: big,
            bottomStart: big,
            topEnd: joinsPrev ? small : big,
            bottomEnd: small,
          )
        : BorderRadiusDirectional.only(
            topEnd: big,
            bottomEnd: big,
            topStart: joinsPrev ? small : big,
            bottomStart: small,
          );
    // AI yordamchi javobi — ilova yozuvida; odam yozgan xabar o'zgarmaydi.
    final plain = mine ? m.content.trim() : supportMaskPhones(m.content.trim());
    final text = m.isAi && !mine ? serverText(context, plain) : plain;
    final time = formatTime(m.createdAt);

    final bubble = Container(
      constraints: BoxConstraints(maxWidth: maxWidth),
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: shape,
        boxShadow: mine || dark
            ? null
            : [BoxShadow(color: cs.shadow.withValues(alpha: 0.05), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (text.isNotEmpty)
            SizedBox(
              width: double.infinity,
              child: Text(
                text,
                style: theme.textTheme.bodyLarge?.copyWith(color: fg, fontSize: 15.5, height: 1.38),
              ),
            ),
          for (final a in m.attachments)
            Padding(
              padding: EdgeInsets.only(top: text.isEmpty ? 0 : 6),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: _FileRow(attachment: a, color: fg, onTap: onOpenFile == null ? null : () => onOpenFile!(a)),
              ),
            ),
          if (time.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              time,
              style: theme.textTheme.labelSmall?.copyWith(color: muted, fontSize: 11, fontWeight: FontWeight.w500),
            ),
          ],
        ],
      ),
    );

    return Padding(
      padding: EdgeInsets.only(top: joinsPrev ? 3 : 12),
      child: Column(
        crossAxisAlignment: mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          if (senderLabel != null)
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 12, bottom: 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (m.isAi) ...[Icon(AppIcons.robot, size: 14, color: cs.primary), const SizedBox(width: 4)],
                  Flexible(
                    child: Text(
                      senderLabel!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelMedium?.copyWith(color: cs.primary, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
          IntrinsicWidth(child: bubble),
        ],
      ),
    );
  }
}

/// Operator yuborgan fayl: qisqich belgisi va nom (ochiladigan bo'lsa — tagiga chizilgan).
class _FileRow extends StatelessWidget {
  const _FileRow({required this.attachment, required this.color, this.onTap});

  final SupportAttachment attachment;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final segments = Uri.tryParse(attachment.url)?.pathSegments ?? const <String>[];
    final name = attachment.name.isNotEmpty ? attachment.name : (segments.isEmpty ? '' : segments.last);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(AppIcons.attach, size: 18, color: color),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w600,
                  decoration: onTap == null ? null : TextDecoration.underline,
                  decorationColor: color,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
