import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/share/share_outbox.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';

/// Pastdagi "fayl yo'lda" paneli: fayl belgisi, nomi (bir nechta bo'lsa — "3 ta fayl"), [hint] (nima qilish kerak),
/// "×" (bekor — fayl tashlanadi) va ixtiyoriy asosiy tugma ([action], masalan "Shu yerga yuklash"). Faqat qutida
/// fayl bo'lsa chiziladi.
class ShareOutboxBar extends ConsumerWidget {
  const ShareOutboxBar({super.key, required this.hint, this.actionLabel, this.onAction});

  final String hint;
  final String? actionLabel;
  final ValueChanged<List<OutboxFile>>? onAction;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final files = ref.watch(shareOutboxProvider);
    if (files == null || files.isEmpty) return const SizedBox.shrink();
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final title = files.length == 1 ? files.first.name : l.shareIncomingCount(files.length);
    return Material(
      key: const ValueKey('share-outbox-bar'),
      color: theme.brightness == Brightness.dark ? cs.surfaceContainerHigh : cs.surface,
      elevation: 8,
      shadowColor: cs.shadow.withValues(alpha: 0.2),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 6, 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(AppIcons.file, color: cs.primary, size: 26),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        FitText(
                          title,
                          minScale: 0.7,
                          style: theme.textTheme.titleSmall!.copyWith(fontWeight: FontWeight.w700),
                        ),
                        Text(hint, style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
                      ],
                    ),
                  ),
                  IconButton(
                    key: const ValueKey('share-outbox-cancel'),
                    tooltip: l.shareCancel,
                    onPressed: () => ref.read(shareOutboxProvider.notifier).clear(),
                    icon: Icon(AppIcons.close, color: cs.onSurfaceVariant),
                  ),
                ],
              ),
              if (actionLabel != null && onAction != null) ...[
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: FilledButton.icon(
                    key: const ValueKey('share-outbox-action'),
                    style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                    onPressed: () {
                      final taken = ref.read(shareOutboxProvider.notifier).take();
                      if (taken != null) onAction!(taken);
                    },
                    icon: const Icon(AppIcons.download, size: 20),
                    label: Text(actionLabel!),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
