import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/widgets/icon_badge.dart';
import 'package:tezkor_himoya_app/core/widgets/process_sheet.dart';

/// Oqim yakuni ("Hisob yaratildi", "Parol yangilandi"): yashil doirada "✓"
/// chizilib chiqadi (`ProcessBadge` — to'lqinli yashil nishon, 2026-11-28), ostida sarlavha va izoh. [busy] bo'lsa izoh yonida kichik
/// aylanuvchi belgi turadi (ilovaga kirilmoqda).
///
/// [action] — kirib bo'lmagan holat uchun tugma (masalan, "Kirishga qaytish").
class AuthDoneView extends StatelessWidget {
  const AuthDoneView({super.key, required this.title, this.subtitle, this.busy = true, this.action});

  final String title;
  final String? subtitle;
  final bool busy;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: 56),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Center(child: ProcessBadge(size: 108)),
          // Belgining shaffof hoshiyasi hisobga olinadi (sarlavhadan uzilmasin).
          SizedBox(height: IconBadge.gapBelow(100, 24)),
          Text(
            title,
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (busy) ...[
                  SizedBox.square(dimension: 14, child: CircularProgressIndicator(strokeWidth: 2, color: cs.primary)),
                  const SizedBox(width: 10),
                ],
                Flexible(
                  child: Text(
                    subtitle!,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
                  ),
                ),
              ],
            ),
          ],
          if (action != null) ...[const SizedBox(height: 28), action!],
        ],
      ),
    );
  }
}
