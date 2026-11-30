import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/features/lawyer_ai/ui/widgets/lawyer_ai_avatar.dart';

/// TH AI tomonidagi xabar: tepada avatar va "TH AI", ostida karta (chap-yuqori
/// burchagi kichik — "dum" tomoni). [tone] — ohangli fon (xato, eslatma).
class LawyerAiReplyFrame extends StatelessWidget {
  const LawyerAiReplyFrame({
    super.key,
    required this.child,
    this.tone,
    this.padding = const EdgeInsets.fromLTRB(16, 14, 16, 8),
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
    const shape = BorderRadiusDirectional.only(
      topStart: Radius.circular(6),
      topEnd: Radius.circular(20),
      bottomStart: Radius.circular(20),
      bottomEnd: Radius.circular(20),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const LawyerAiAvatar(size: 26),
            const SizedBox(width: 8),
            Flexible(
              child: Text(l.lawyerAiTitle, style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700)),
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
