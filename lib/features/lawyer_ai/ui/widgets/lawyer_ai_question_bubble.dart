import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_colors.dart';

/// Advokat savoli: o'ngda, brend ko'k pufakcha (pastki o'ng burchagi kichik).
/// Matn foydalanuvchiniki — o'girilmaydi; belgilab nusxa olish mumkin.
class LawyerAiQuestionBubble extends StatelessWidget {
  const LawyerAiQuestionBubble({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    // Qorong'i temada ham oq matn kontrasti yetarli bo'lsin.
    final bg = theme.brightness == Brightness.dark ? AppColors.brandBlue : cs.primary;
    return Align(
      alignment: AlignmentDirectional.centerEnd,
      child: FractionallySizedBox(
        widthFactor: 0.82,
        alignment: AlignmentDirectional.centerEnd,
        child: Align(
          alignment: AlignmentDirectional.centerEnd,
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
      ),
    );
  }
}
