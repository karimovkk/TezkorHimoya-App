import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/utils/reduce_motion.dart';
import 'package:tezkor_himoya_app/core/widgets/action_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/capsule_filter_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';

/// Filtrlar oynasidagi bitta guruh ("Kim olgan", "Xizmat turi", "Davr",
/// "Saralash" …): nomi, variantlar (qiymat — matn kalit) va standart qiymat.
class WorkFilterGroup {
  const WorkFilterGroup({required this.key, required this.title, required this.options, this.initial = ''});

  /// Natija xaritasidagi kalit.
  final String key;
  final String title;

  /// Variantlar: qiymat va nomi (son — ixtiyoriy).
  final List<CapsuleFilter<String>> options;

  /// Standart ("Hammasi") qiymat — "Filtrlarni tozalash" shunga qaytaradi.
  final String initial;
}

/// Ish ro'yxatlarining filtrlar oynasi (2026-11-23, web `WorkFilterBar`):
/// pastdan chiqadi, har guruh — sarlavha va kapsulalar (bitta tanlov; ro'yxat
/// filtridagi [CapsuleFilterBar] ko'rinishida),
/// pastda "Natijalarni ko'rsatish" va "Filtrlarni tozalash" (yoki "Yopish").
/// Oyna yopilsa — null (o'zgarish qo'llanmaydi); aks holda yangi tanlovlar
/// (guruh kaliti → qiymat). [count] — variant yonidagi son (joriy tanlovlar
/// bilan, null — son yo'q).
Future<Map<String, String>?> showWorkFilterSheet(
  BuildContext context, {
  required List<WorkFilterGroup> groups,
  required Map<String, String> selected,
  int? Function(String group, String value, Map<String, String> selection)? count,
}) => showActionSheet<Map<String, String>>(
  context,
  builder: (_) => _FilterSheet(groups: groups, selected: selected, count: count),
);

/// Standart qiymatdan farq qiladigan guruhlar soni ("Filtrlar" tugmasidagi son).
int workFilterCount(List<WorkFilterGroup> groups, Map<String, String> selected) =>
    groups.where((g) => (selected[g.key] ?? g.initial) != g.initial).length;

class _FilterSheet extends StatefulWidget {
  const _FilterSheet({required this.groups, required this.selected, required this.count});

  final List<WorkFilterGroup> groups;
  final Map<String, String> selected;
  final int? Function(String group, String value, Map<String, String> selection)? count;

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late final Map<String, String> _value = {for (final g in widget.groups) g.key: widget.selected[g.key] ?? g.initial};

  Map<String, String> get _defaults => {for (final g in widget.groups) g.key: g.initial};

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dirty = workFilterCount(widget.groups, _value) > 0;
    return ActionSheet(
      title: l.aiWorkFilters,
      confirmLabel: l.aiWorkFilterShow,
      onConfirm: () => Navigator.of(context).pop(Map<String, String>.of(_value)),
      cancelLabel: dirty ? l.aiWorkFilterReset : l.commonClose,
      onCancel: () => Navigator.of(context).pop(dirty ? _defaults : null),
      children: [
        for (var i = 0; i < widget.groups.length; i++) ...[
          if (i > 0) const SizedBox(height: 16),
          Text(widget.groups[i].title, style: theme.textTheme.titleSmall?.copyWith(color: cs.onSurfaceVariant)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final o in widget.groups[i].options)
                _Choice(
                  label: o.label,
                  count: o.count ?? widget.count?.call(widget.groups[i].key, o.value, _value),
                  selected: (_value[widget.groups[i].key] ?? widget.groups[i].initial) == o.value,
                  onTap: () => setState(() => _value[widget.groups[i].key] = o.value),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

/// Oynadagi bitta tanlov — ro'yxat filtridagi kapsula ko'rinishida (tanlangani
/// to'liq ko'k, oq yozuv; qolgani — oq, ingichka chegara; nom yonida son). Uzun
/// nom ("Экспресс-видеоконсультация") tor ekranda katta matnda so'z o'rtasidan
/// bo'linmaydi — shrift biroz kichrayadi. Kapsula 44 pt, bosiladigan joy 48 pt.
class _Choice extends StatelessWidget {
  const _Choice({required this.label, required this.count, required this.selected, required this.onTap});

  final String label;
  final int? count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final fill = dark ? AppColors.brandBlue : cs.primary;
    final fg = selected ? cs.onPrimary : cs.onSurface;
    final n = count;
    final style = theme.textTheme.labelLarge!.copyWith(
      color: fg,
      fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
    );
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          customBorder: const StadiumBorder(),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: AnimatedContainer(
              duration: motionDurationOf(context, const Duration(milliseconds: 200)),
              curve: Curves.easeOutCubic,
              constraints: const BoxConstraints(minHeight: 44),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: selected ? fill : (dark ? cs.surfaceContainerLow : cs.surface),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: selected ? fill : cs.outlineVariant),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: FitText(label, style: style, minScale: 0.55, textAlign: TextAlign.center),
                  ),
                  if (n != null) ...[
                    const SizedBox(width: 8),
                    Text(
                      '$n',
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: selected ? cs.onPrimary.withValues(alpha: 0.8) : cs.onSurfaceVariant,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
