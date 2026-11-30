import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/app_button.dart';
import 'package:tezkor_himoya_app/core/widgets/icon_tile.dart';
import 'package:tezkor_himoya_app/core/widgets/select_sheet.dart';

import 'package:tezkor_himoya_app/features/lawyers/logic/lawyers_filter.dart';
import 'package:tezkor_himoya_app/features/lawyers/logic/seller_filter.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/lawyers_labels.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/lawyers_style.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/widgets/filter_choice_grid.dart';

/// Filtrlar oynasi (pastdan) — sodda (2026-11-18, foydalanuvchi: "dizaynini
/// soddaroq, oddiy qil"):
/// - tepada ikki tanlash qatori: yo'nalish (faqat [categories] berilsa —
///   kategoriya sahifasida yo'nalish allaqachon tanlangan, takrorlanmaydi) va
///   hudud (doim 14 ta) → [showSelectSheet];
/// - keyin teng enli tugmalar: mutaxassis turi, reyting, tajriba, til.
///
/// Sarlavhada tanlovlar soni va "Tozalash" (faqat oynadagi tanlovlarni
/// tozalaydi: qidiruv matni, tanlangan xizmat va kategoriya sahifasining
/// yo'nalishi qoladi). Pastdagi tugma natijalar sonini ([countOf]) ko'rsatadi
/// va yangi [LawyersFilter] ni qaytaradi; oyna yopilsa — o'zgarishsiz (null).
class LawyersFilterSheet extends StatefulWidget {
  const LawyersFilterSheet({
    super.key,
    required this.initial,
    required this.countOf,
    required this.sellerTypes,
    required this.languages,
    this.categories = const [],
  });

  final LawyersFilter initial;

  /// Shu filtr bilan nechta natija (mutaxassis yoki xizmat) chiqadi.
  final int Function(LawyersFilter filter) countOf;

  /// `advokat`, `yurist` — ro'yxatda borlari.
  final List<String> sellerTypes;

  /// Til kodlari (`languageOptions`).
  final List<String> languages;

  /// Yo'nalish variantlari (ID → nom); bo'sh — yo'nalish qatori yo'q.
  final List<FilterOption> categories;

  static Future<LawyersFilter?> show(
    BuildContext context, {
    required LawyersFilter initial,
    required int Function(LawyersFilter filter) countOf,
    required List<String> sellerTypes,
    required List<String> languages,
    List<FilterOption> categories = const [],
  }) => showModalBottomSheet<LawyersFilter>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    // Ildiz navigatorida: "Xizmatlar" tabi ildizidan ochilganda pastki menyu
    // oyna ostida qoladi va bosilmaydi (iOS 26 shisha menyusi ustiga chiqmaydi).
    useRootNavigator: true,
    builder: (_) => LawyersFilterSheet(
      initial: initial,
      countOf: countOf,
      sellerTypes: sellerTypes,
      languages: languages,
      categories: categories,
    ),
  );

  @override
  State<LawyersFilterSheet> createState() => _LawyersFilterSheetState();
}

class _LawyersFilterSheetState extends State<LawyersFilterSheet> {
  late LawyersFilter _f = widget.initial;

  /// Ro'yxat surilganmi (sarlavha ostidagi chiziq uchun).
  bool _scrolled = false;

  bool get _withCategory => widget.categories.isNotEmpty;

  void _set(LawyersFilter next) {
    if (next == _f) return;
    HapticFeedback.selectionClick();
    setState(() => _f = next);
  }

  Future<void> _pick({
    required String title,
    required String current,
    required List<FilterOption> options,
    required ValueChanged<String> onPicked,
  }) async {
    final v = await showSelectSheet<String>(
      context,
      title: title,
      selected: current,
      options: [for (final o in options) SelectOption(value: o.value, label: o.label)],
    );
    if (v != null && mounted) onPicked(v);
  }

  bool _onScroll(ScrollNotification n) {
    if (n.depth == 0) {
      final scrolled = n.metrics.pixels > 0.5;
      if (scrolled != _scrolled) setState(() => _scrolled = scrolled);
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final lang = Localizations.localeOf(context).languageCode;
    final count = widget.countOf(_f);

    final any = FilterChoice<String>(value: '', label: l.lawyersFilterAny);
    final typeChoices = [
      FilterChoice<String>(value: '', label: l.lawyersKindAll),
      for (final t in {...widget.sellerTypes, if (_f.sellerType.isNotEmpty) _f.sellerType})
        FilterChoice<String>(value: t, label: sellerTypeLabel(l, t)),
    ];
    final ratingChoices = [
      any,
      for (final r in LawyersFilter.ratingSteps)
        FilterChoice<String>(
          value: r,
          label: '${lang == 'en' ? r : r.replaceAll('.', ',')}+',
          icon: AppIcons.starFill,
          iconColor: ratingColor(cs),
        ),
    ];
    final expChoices = [
      any,
      for (final n in LawyersFilter.experienceSteps) FilterChoice<String>(value: '$n', label: l.lawyersFilterExpN(n)),
    ];
    final langChoices = [
      any,
      for (final v in {...widget.languages, if (_f.language.isNotEmpty) _f.language})
        FilterChoice<String>(value: v, label: langLabel(l, v)),
    ];
    final regionChoices = <FilterOption>[
      (value: '', label: l.lawyersFilterAllRegions),
      ...regionOptions(sellerLabels(l)),
    ];
    final categoryChoices = <FilterOption>[(value: '', label: l.lawyersFilterAllAreas), ...widget.categories];
    String labelOf(List<FilterOption> list, String value) {
      for (final o in list) {
        if (o.value == value) return o.label;
      }
      return list.first.label;
    }

    final pickers = <Widget>[
      if (_withCategory)
        _PickerRow(
          key: const ValueKey('filter-category'),
          icon: AppIcons.layers,
          label: l.lawyersFilterArea,
          value: labelOf(categoryChoices, _f.category),
          active: _f.category.isNotEmpty,
          onTap: () => _pick(
            title: l.lawyersFilterArea,
            current: _f.category,
            options: categoryChoices,
            // Yo'nalish almashsa — tanlangan xizmat va eski yo'nalish kaliti tozalanadi.
            onPicked: (v) => _set(v == _f.category ? _f : _f.copyWith(category: v, service: '', area: '')),
          ),
        ),
      _PickerRow(
        key: const ValueKey('filter-region'),
        icon: AppIcons.place,
        label: l.lawyersFilterRegion,
        value: labelOf(regionChoices, _f.region),
        active: _f.region.isNotEmpty,
        onTap: () => _pick(
          title: l.lawyersFilterRegion,
          current: _f.region,
          options: regionChoices,
          onPicked: (v) => _set(_f.copyWith(region: v)),
        ),
      ),
    ];

    final sections = <Widget>[
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < pickers.length; i++) ...[if (i > 0) const SizedBox(height: FilterTile.gap), pickers[i]],
        ],
      ),
      if (typeChoices.length > 1)
        _Section(
          title: l.lawyersFilterSellerType,
          child: FilterChoiceGrid<String>(
            key: const ValueKey('filter-type'),
            choices: typeChoices,
            selected: _f.sellerType,
            onSelected: (v) => _set(_f.copyWith(sellerType: v)),
          ),
        ),
      _Section(
        title: l.lawyersFilterRating,
        child: FilterChoiceGrid<String>(
          key: const ValueKey('filter-rating'),
          choices: ratingChoices,
          selected: _f.minRating,
          onSelected: (v) => _set(_f.copyWith(minRating: v)),
        ),
      ),
      _Section(
        title: l.lawyersFilterExperience,
        child: FilterChoiceGrid<String>(
          key: const ValueKey('filter-experience'),
          choices: expChoices,
          selected: _f.minExp,
          onSelected: (v) => _set(_f.copyWith(minExp: v)),
        ),
      ),
      if (langChoices.length > 1)
        _Section(
          title: l.lawyersFilterLanguage,
          child: FilterChoiceGrid<String>(
            key: const ValueKey('filter-language'),
            choices: langChoices,
            // Til nomlari uzun ("Английский"): qatorda 3 tagacha (4 ta — 2 + 2).
            maxPerRow: 3,
            selected: _f.language,
            onSelected: (v) => _set(_f.copyWith(language: v)),
          ),
        ),
    ];

    final selected = _f.sheetCount(withCategory: _withCategory);
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.88,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (context, scroll) => Column(
        children: [
          _Header(
            count: selected,
            onClear: () => _set(_f.clearedSheet(keepCategory: !_withCategory)),
          ),
          AnimatedOpacity(
            opacity: _scrolled ? 1 : 0,
            duration: motionOf(context),
            child: Divider(height: 1, color: cs.outlineVariant),
          ),
          Expanded(
            child: NotificationListener<ScrollNotification>(
              onNotification: _onScroll,
              child: ListView(
                controller: scroll,
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                children: [
                  for (var i = 0; i < sections.length; i++) ...[if (i > 0) const SizedBox(height: 22), sections[i]],
                ],
              ),
            ),
          ),
          Divider(height: 1, color: cs.outlineVariant),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
              child: AppButton(label: l.lawyersFiltersShow(count), onPressed: () => Navigator.of(context).pop(_f)),
            ),
          ),
        ],
      ),
    );
  }
}

/// Oyna sarlavhasi: "Filtrlar", tanlovlar soni va "Tozalash" (tanlov
/// bo'lmasa o'chiq).
class _Header extends StatelessWidget {
  const _Header({required this.count, required this.onClear});

  final int count;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 8, 8),
      child: Row(
        children: [
          Expanded(
            child: Row(
              children: [
                Flexible(
                  child: Text(
                    l.lawyersFilters,
                    style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(width: 8),
                AnimatedSwitcher(
                  duration: motionOf(context),
                  transitionBuilder: (child, a) => ScaleTransition(scale: a, child: child),
                  child: count == 0
                      ? const SizedBox.shrink(key: ValueKey(0))
                      : Semantics(
                          key: ValueKey(count),
                          label: '${l.lawyersFilters}: $count',
                          excludeSemantics: true,
                          child: Container(
                            constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
                            padding: const EdgeInsets.symmetric(horizontal: 7),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: dark ? cs.primaryContainer : cs.primary,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              '$count',
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: dark ? cs.onPrimaryContainer : cs.onPrimary,
                                fontWeight: FontWeight.w700,
                                height: 1.1,
                              ),
                            ),
                          ),
                        ),
                ),
              ],
            ),
          ),
          TextButton(onPressed: count > 0 ? onClear : null, child: Text(l.lawyersSearchClear)),
        ],
      ),
    );
  }
}

/// Filtr bo'limi: sarlavha va ostida teng enli tugmalar.
class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(title, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 10),
        child,
      ],
    );
  }
}

/// Uzun ro'yxatli filtr qatori (yo'nalish, hudud): belgi, nomi, joriy
/// qiymati va o'q; bosilsa tanlash oynasi. Tanlangan qiymat — ko'k.
class _PickerRow extends StatelessWidget {
  const _PickerRow({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final radius = BorderRadius.circular(FilterTile.radius);
    return Semantics(
      button: true,
      child: AnimatedContainer(
        duration: motionOf(context),
        curve: Curves.easeOut,
        decoration: FilterTile.decoration(theme, selected: active),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: radius,
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
              child: Row(
                children: [
                  IconTile(icon: icon, size: 36, selected: active),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(label, style: theme.textTheme.labelMedium?.copyWith(color: cs.onSurfaceVariant)),
                        const SizedBox(height: 2),
                        Text(
                          value,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: FilterTile.foreground(theme, selected: active),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  Icon(AppIcons.chevronRight, size: 18, color: cs.onSurfaceVariant),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
