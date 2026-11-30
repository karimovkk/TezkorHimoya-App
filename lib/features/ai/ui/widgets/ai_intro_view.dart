import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/fade_slide_in.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_badge.dart';
import 'package:tezkor_himoya_app/features/ai/ui/widgets/ai_suggestion_grid.dart';

/// Yangi chatning bo'sh holati: katta AI belgisi, salomlashish, tayyor
/// savollar (2 × 2) va maxfiylik eslatmasi — ketma-ket yumshoq paydo bo'ladi.
class AiIntroView extends StatelessWidget {
  const AiIntroView({super.key, required this.onAsk, this.userName = ''});

  /// null — savol berib bo'lmaydi (mehmon limiti tugagan).
  final ValueChanged<String>? onAsk;
  final String userName;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final t = theme.textTheme;
    final cs = theme.colorScheme;
    Widget item(int i, Widget child) => FadeSlideIn(delay: Duration(milliseconds: 40 * i), child: child);
    return ListView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
      children: [
        const Center(child: IconBadge(icon: AppIcons.duoAi, size: 76)),
        SizedBox(height: IconBadge.gapBelow(76)),
        item(
          0,
          Column(
            children: [
              if (userName.isNotEmpty) ...[
                Text(l.aiHi(userName), textAlign: TextAlign.center, style: t.titleMedium?.copyWith(color: cs.onSurfaceVariant)),
                const SizedBox(height: 2),
              ],
              Text(l.aiEmptyTitle, textAlign: TextAlign.center, style: t.headlineSmall),
              const SizedBox(height: 8),
              Text(
                l.aiEmptyText,
                textAlign: TextAlign.center,
                style: t.bodyMedium?.copyWith(color: cs.onSurfaceVariant, height: 1.45),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        item(1, AiSuggestionGrid(onAsk: onAsk)),
        const SizedBox(height: 16),
        item(
          2,
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 1),
                child: Icon(AppIcons.shieldCheck, size: 16, color: cs.onSurfaceVariant),
              ),
              const SizedBox(width: 8),
              Expanded(child: Text(l.aiPrivacyNote, style: t.bodySmall?.copyWith(color: cs.onSurfaceVariant))),
            ],
          ),
        ),
      ],
    );
  }
}
