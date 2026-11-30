import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';

/// Profil pastidagi qotirilgan panel: mijoz bilan mutaxassis o'rtasida
/// mavjud xususiy chat bo'lsagina — "Chatni ochish" (och, to'liq enli).
class LawyerDetailBottomBar extends StatelessWidget {
  const LawyerDetailBottomBar({super.key, required this.onChat});

  final VoidCallback onChat;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: dark ? cs.surfaceContainerLow : cs.surface,
        border: dark ? Border(top: BorderSide(color: cs.outlineVariant)) : null,
        boxShadow: dark
            ? null
            : [BoxShadow(color: cs.shadow.withValues(alpha: 0.06), blurRadius: 16, offset: const Offset(0, -4))],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: FilledButton.icon(
            key: const ValueKey('lawyer-private-chat'),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
              padding: const EdgeInsets.symmetric(horizontal: 18),
              backgroundColor: cs.primary.withValues(alpha: dark ? 0.18 : 0.1),
              foregroundColor: cs.primary,
            ),
            onPressed: onChat,
            icon: const Icon(AppIcons.chat, size: 20),
            label: Text(l.lawyersPrivateChatOpen, textAlign: TextAlign.center),
          ),
        ),
      ),
    );
  }
}
