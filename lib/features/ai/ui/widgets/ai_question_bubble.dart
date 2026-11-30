import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_colors.dart';

/// Foydalanuvchi savoli: o'ng tomonda, brend ko'k pufakcha (pastki o'ng
/// burchagi kichik — "dum"). Matnni belgilab nusxa olish mumkin.
class AiQuestionBubble extends StatelessWidget {
  const AiQuestionBubble({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    // Qorong'i temada ham oq matn kontrasti yetarli bo'lsin (tugmalar kabi).
    final bg = theme.brightness == Brightness.dark ? AppColors.brandBlue : cs.primary;
    final maxWidth = MediaQuery.sizeOf(context).width * 0.8;
    return Align(
      alignment: AlignmentDirectional.centerEnd,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: bg,
            borderRadius: const BorderRadiusDirectional.only(
              topStart: Radius.circular(20),
              topEnd: Radius.circular(20),
              bottomStart: Radius.circular(20),
              bottomEnd: Radius.circular(6),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 11),
            child: DefaultSelectionStyle(
              selectionColor: cs.onPrimary.withValues(alpha: 0.32),
              cursorColor: cs.onPrimary,
              child: SelectableText(
                text,
                style: theme.textTheme.bodyLarge?.copyWith(color: cs.onPrimary, fontSize: 15.5, height: 1.4),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
