import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';

import 'package:tezkor_himoya_app/features/lawyers/logic/lawyers_filter.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/lawyers_labels.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/widgets/choice_pill.dart';

/// Faol filtrlar: gorizontal qatorda "×" li chiplar, bosilsa o'sha filtr olib
/// tashlanadi. Faol filtr bo'lmasa hech narsa chizilmaydi.
///
/// Kategoriya sahifasida yo'nalish chip bo'lmaydi ([includeCategory] false) —
/// u sahifa boshida ko'rinadi.
class ActiveFiltersRow extends StatelessWidget {
  const ActiveFiltersRow({
    super.key,
    required this.filter,
    required this.onChanged,
    required this.categoryName,
    required this.serviceName,
    this.includeCategory = true,
  });

  final LawyersFilter filter;
  final ValueChanged<LawyersFilter> onChanged;

  /// Tanlangan kategoriya/xizmat nomi (ID → nom, ilova yozuvida).
  final String Function(String id) categoryName;
  final String Function(String id) serviceName;
  final bool includeCategory;

  /// Chiplar: (belgi, nom, o'sha filtrsiz holat).
  static List<(IconData?, String, LawyersFilter)> chipsOf(
    AppLocalizations l,
    LawyersFilter f, {
    required String lang,
    required String Function(String id) categoryName,
    required String Function(String id) serviceName,
    bool includeCategory = true,
  }) => [
    if (includeCategory && f.category.isNotEmpty)
      (AppIcons.layers, categoryName(f.category), f.copyWith(category: '', service: '')),
    if (includeCategory && f.category.isEmpty && f.area.isNotEmpty)
      (AppIcons.layers, legalAreaTitle(l, f.area), f.copyWith(area: '')),
    if (f.service.isNotEmpty) (AppIcons.document, serviceName(f.service), f.copyWith(service: '')),
    if (f.sellerType.isNotEmpty) (AppIcons.work, sellerTypeLabel(l, f.sellerType), f.copyWith(sellerType: '')),
    if (f.region.isNotEmpty) (AppIcons.place, regionName(l, f.region), f.copyWith(region: '')),
    if (f.minRating.isNotEmpty)
      (
        AppIcons.starFill,
        '${lang == 'en' ? f.minRating : f.minRating.replaceAll('.', ',')}+',
        f.copyWith(minRating: ''),
      ),
    if (f.minExp.isNotEmpty)
      (AppIcons.experience, l.lawyersFilterExpN(int.tryParse(f.minExp) ?? 0), f.copyWith(minExp: '')),
    if (f.language.isNotEmpty) (AppIcons.translate, langLabel(l, f.language), f.copyWith(language: '')),
  ];

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final chips = chipsOf(
      l,
      filter,
      lang: Localizations.localeOf(context).languageCode,
      categoryName: categoryName,
      serviceName: serviceName,
      includeCategory: includeCategory,
    );
    if (chips.isEmpty) return const SizedBox.shrink();
    return SizedBox(
      height: 34,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: chips.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final (icon, label, without) = chips[i];
          return ChoicePill(
            dense: true,
            raised: true,
            icon: icon,
            label: label,
            trailingIcon: AppIcons.close,
            selected: false,
            onTap: () => onChanged(without),
          );
        },
      ),
    );
  }
}
