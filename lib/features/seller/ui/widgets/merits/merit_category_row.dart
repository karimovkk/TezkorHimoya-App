import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/widgets/form_kit/form_kit.dart';
import 'package:tezkor_himoya_app/core/widgets/select_sheet.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/category_node.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/service_category.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/category_names.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/merits/merit_glyphs.dart';

/// Kategoriya qatori (yutuq va tajriba formalari): `FormFieldRow` — glif,
/// yorliq, tanlangan nom yoki "Kategoriyani tanlang", bosilsa pastdan
/// qidiruvli ro'yxat (`showSelectSheet`; subkategoriyasi bor kategoriya
/// ostida "N ta yo'nalish"). Ro'yxat kech kelsa ham tanlangani o'zi to'ladi
/// (yuklanayotganda — o'ngda aylana); xatoda — sabab va "Qayta urinish"
/// (butun qator bosiladi).
/// [locked] — tahrirda kategoriya o'zgarmaydi (qator nofaol).
class MeritCategoryRow extends StatelessWidget {
  const MeritCategoryRow({
    super.key,
    required this.label,
    required this.categories,
    required this.value,
    required this.onChanged,
    required this.onRetry,
    this.tree,
    this.fallbackTitle = '',
    this.locked = false,
    this.error,
  });

  final String label;
  final AsyncValue<List<ServiceCategory>> categories;

  /// Daraxt (subkategoriyalar soni uchun; yutuqda yo'q).
  final AsyncValue<List<CategoryNode>>? tree;
  final String value;

  /// Ro'yxat kelmaguncha ko'rsatiladigan nom (yozuvning `category_title`).
  final String fallbackTitle;
  final ValueChanged<String> onChanged;
  final VoidCallback onRetry;
  final bool locked;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final cs = Theme.of(context).colorScheme;
    final list = categories.value ?? const <ServiceCategory>[];
    final nodes = tree?.value ?? const <CategoryNode>[];
    String name(ServiceCategory c) => categoryLabel(l, lang, slug: c.slug, title: c.title);
    final picked = list.where((c) => c.id == value).firstOrNull;
    final shown = picked != null
        ? name(picked)
        : (value.isNotEmpty && fallbackTitle.isNotEmpty ? categoryLabel(l, lang, title: fallbackTitle) : '');
    final loading = categories.isLoading && list.isEmpty || (tree?.isLoading ?? false) && nodes.isEmpty;
    final failed = !loading && (categories.hasError && list.isEmpty || (tree?.hasError ?? false) && nodes.isEmpty);

    Future<void> pick() async {
      final chosen = await showSelectSheet<String>(
        context,
        title: label,
        selected: value.isEmpty ? null : value,
        searchable: list.length > 8,
        options: [
          for (final c in list)
            SelectOption(
              value: c.id,
              label: name(c),
              subtitle: () {
                final n = nodes.where((x) => x.id == c.id).firstOrNull?.children.length ?? 0;
                return n > 0 ? l.sellerMeritsSubsN(n) : null;
              }(),
            ),
        ],
      );
      if (chosen != null) onChanged(chosen);
    }

    // Xatoda butun qator "Qayta urinish" (ekran o'quvchida ham — qator bitta tugma).
    final Widget? trailing;
    if (loading) {
      trailing = SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2, color: cs.primary));
    } else if (failed) {
      trailing = Text(
        l.commonRetry,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(color: cs.primary, fontWeight: FontWeight.w700),
      );
    } else {
      trailing = null;
    }
    return FormFieldRow(
      key: const ValueKey('merit-category-row'),
      image: MeritGlyphs.tag,
      label: label,
      value: shown,
      placeholder: loading ? l.sellerMeritsCategoryLoading : l.sellerCabinetPickCategory,
      trailing: trailing,
      enabled: !locked,
      error: failed ? l.sellerMeritsCategoryFailed : error,
      onTap: failed ? onRetry : (locked || loading || list.isEmpty ? null : pick),
    );
  }
}

/// Subkategoriya nomi ilova yozuvida (daraxtda topilmasa — '').
String meritSubcategoryName(AppLocalizations l, List<CategoryNode> tree, String categoryId, String id) {
  if (id.isEmpty) return '';
  final title = tree
      .where((n) => n.id == categoryId)
      .expand((n) => n.children)
      .where((c) => c.id == id)
      .map((c) => c.title)
      .firstOrNull;
  return title == null ? '' : serverTextIn(l, title);
}
