import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/status_chip.dart';

import 'chat_labels.dart';

/// Sarlavha ostidagi oq qator: xizmat va ish raqami, bekor qilish muhokamasi
/// belgisi va ishning holati.
class ChatRecordStrip extends StatelessWidget {
  const ChatRecordStrip({super.key, this.service = '', this.workId = '', this.status = '', this.discussion = false});

  /// Xizmat nomi ('' — ko'rsatilmaydi, masalan sarlavhada allaqachon bor).
  final String service;
  final String workId;

  /// Tezkor advokat yozuvining holati ('' — yo'q).
  final String status;

  /// Bekor qilish muhokamasi xonasi.
  final bool discussion;

  bool get isEmpty => service.isEmpty && workId.isEmpty && status.isEmpty && !discussion;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final meta = [if (service.isNotEmpty) service, if (workId.isNotEmpty) '#$workId'].join(' · ');
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: dark ? cs.surfaceContainerLow : cs.surface,
        border: Border(bottom: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.7))),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
        child: Wrap(
          spacing: 8,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (meta.isNotEmpty)
              Tooltip(
                message: workId.isNotEmpty ? l.chatWorkId : '',
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      service.isNotEmpty ? AppIcons.lightningFill : AppIcons.assignment,
                      size: 15,
                      color: cs.primary,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(meta, style: theme.textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w600)),
                    ),
                  ],
                ),
              ),
            // Bekor qilish muhokamasi — ma'lumot (ko'k): sariq ogohlantirish emas.
            if (discussion) StatusChip(label: l.chatCancellationDiscussion, tone: AppTone.info, wrap: true),
            if (status.isNotEmpty)
              StatusChip(label: chatUrgentStatusLabel(l, status), tone: chatUrgentStatusTone(status), wrap: true),
          ],
        ),
      ),
    );
  }
}
