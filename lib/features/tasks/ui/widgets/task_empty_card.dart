import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/inline_action.dart';
import 'package:tezkor_himoya_app/core/widgets/tinted_glyph.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';

/// Hali bitta ham vazifa yo'q (2026-11-24, "yetim element yo'q" qoidasi —
/// bo'sh holat glifli karta): oq karta ichida katta fonsiz glif, sarlavha,
/// bir-ikki gap, asosiy "Vazifa qo'shish" ([onAdd]; faqat o'qish rejimida —
/// yo'q) va "Qanday ishlaydi?" ([onHow] — robotli tanishtiruv).
class TaskEmptyCard extends StatelessWidget {
  const TaskEmptyCard({super.key, this.onAdd, this.onHow});

  final VoidCallback? onAdd;
  final VoidCallback? onHow;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final add = onAdd;
    final how = onHow;
    return AppCard(
      padding: const EdgeInsets.fromLTRB(20, 26, 20, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Center(child: TintedGlyph(image: 'assets/images/glyphs/checklist.png', size: 64)),
          const SizedBox(height: 16),
          Semantics(
            header: true,
            child: FitText(
              l.tasksEmptyTitle,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge!.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(height: 6),
          FitText(
            l.tasksEmptyLead,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium!.copyWith(color: cs.onSurfaceVariant, height: 1.4),
          ),
          if (add != null) ...[
            const SizedBox(height: 20),
            WideButton(key: const ValueKey('tasks-empty-add'), label: l.tasksAdd, icon: AppIcons.add, onPressed: add),
          ],
          if (how != null) ...[
            SizedBox(height: add == null ? 16 : 6),
            TextButton.icon(
              key: const ValueKey('tasks-empty-how'),
              style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
              onPressed: how,
              icon: const Icon(AppIcons.help, size: 20),
              label: FitText(l.tasksEmptyHow, style: const TextStyle()),
            ),
          ],
        ],
      ),
    );
  }
}

/// Tanlangan filtrda vazifa yo'q: kichik glifli karta — bosqich glifi
/// ([image]), qisqa matn va (mumkin bo'lsa) "Vazifa qo'shish" ([onAdd]).
class TaskFilterEmptyCard extends StatelessWidget {
  const TaskFilterEmptyCard({super.key, required this.image, required this.text, this.onAdd});

  final String image;
  final String text;
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final add = onAdd;
    return AppCard(
      padding: const EdgeInsets.fromLTRB(18, 22, 18, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(child: TintedGlyph(image: image, size: 44)),
          const SizedBox(height: 12),
          FitText(
            text,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyLarge!.copyWith(fontWeight: FontWeight.w600, height: 1.35),
          ),
          if (add != null) ...[
            const SizedBox(height: 14),
            InlineAction(
              key: const ValueKey('tasks-filter-add'),
              label: l.tasksAdd,
              icon: AppIcons.add,
              chevron: false,
              expand: true,
              onPressed: add,
            ),
          ],
        ],
      ),
    );
  }
}
