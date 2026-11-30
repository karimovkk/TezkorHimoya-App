import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/features/ai/ui/widgets/ai_avatar.dart';

/// AI tomonidagi xabar: tepada avatar va "Tezkor Himoya AI", ostida
/// karta (chap-yuqori burchagi kichik — "dum" tomoni). [tone] berilsa —
/// ohangli fon (xato yoki "topilmadi" xabarnomasi).
class AiAnswerCard extends StatelessWidget {
  const AiAnswerCard({
    super.key,
    required this.child,
    this.tone,
    this.padding = const EdgeInsets.fromLTRB(16, 14, 16, 12),
  });

  final Widget child;
  final AppTone? tone;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final toned = tone?.colors(cs);
    const shape = BorderRadius.only(
      topLeft: Radius.circular(6),
      topRight: Radius.circular(20),
      bottomLeft: Radius.circular(20),
      bottomRight: Radius.circular(20),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const AiAvatar(size: 26),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                l.aiHeroTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        DecoratedBox(
          decoration: BoxDecoration(
            color: toned?.$1 ?? (dark ? cs.surfaceContainerLow : cs.surface),
            borderRadius: shape,
            border: dark && toned == null ? Border.all(color: cs.outlineVariant) : null,
            boxShadow: dark || toned != null
                ? null
                : [
                    BoxShadow(color: cs.shadow.withValues(alpha: 0.05), blurRadius: 18, offset: const Offset(0, 6)),
                    BoxShadow(color: cs.shadow.withValues(alpha: 0.03), blurRadius: 3, offset: const Offset(0, 1)),
                  ],
          ),
          child: Padding(padding: padding, child: child),
        ),
      ],
    );
  }
}
