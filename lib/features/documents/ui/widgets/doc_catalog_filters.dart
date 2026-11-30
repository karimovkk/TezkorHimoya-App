import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/select_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/skeleton.dart';

import 'package:tezkor_himoya_app/features/documents/data/models/doc_template_category.dart';
import 'package:tezkor_himoya_app/features/documents/logic/doc_catalog_filter.dart';
import 'package:tezkor_himoya_app/features/documents/logic/doc_categories_controller.dart';
import 'package:tezkor_himoya_app/features/documents/ui/widgets/doc_filter_bar.dart';
import 'package:tezkor_himoya_app/features/documents/ui/widgets/doc_labels.dart';

/// Katalog filtri: "Hammasi" va yo'nalishlar — Buyurtmalar filtridagi
/// kapsulalar, doim bitta qatorda (C2, 2026-11-23: sig'masa — qator suriladi,
/// [DocFilterBar]). Yo'nalishlar yuklanayotganda — bir qator skelet;
/// yuklanmasa (xato yoki bo'sh) — bo'lim ko'rsatilmaydi, katalog baribir
/// ishlaydi.
class DocCatalogFilters extends ConsumerWidget {
  const DocCatalogFilters({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final filter = ref.watch(docCatalogFilterProvider);
    final notifier = ref.read(docCatalogFilterProvider.notifier);
    final async = ref.watch(docCategoriesProvider);
    if (async.isLoading && !async.hasValue) return const _PillsSkeleton();
    final categories = async.value ?? const <DocTemplateCategory>[];
    if (categories.isEmpty) return const SizedBox.shrink();
    final total = categories.fold(0, (sum, c) => sum + c.templatesCount);
    return DocFilterBar<String>(
      title: l.documentsCategoriesTitle,
      name: l.docFiltersCategory,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      value: filter.category,
      items: [
        ('', l.commonAll),
        for (final c in categories) (c.key, docCategoryLabel(l, c.key, fallback: c.title)),
      ],
      // B variantning oynasida — har yo'nalishdagi shablonlar soni.
      subtitles: {
        if (total > 0) '': l.documentsTemplatesCount(total),
        for (final c in categories)
          if (c.templatesCount > 0) c.key: l.documentsTemplatesCount(c.templatesCount),
      },
      onChanged: notifier.setCategory,
    );
  }
}

/// Shablon tili tanlagichi — natijalar sarlavhasining o'ng tomonida, faqat
/// katalogda bittadan ko'p til bo'lsa: joriy til va "⌄"; bosilsa ilova
/// tanlash oynasi ([showSelectSheet]).
class DocLanguageButton extends ConsumerWidget {
  const DocLanguageButton({super.key});

  /// Katalogdagi tillar (yo'nalishlardan, tartiblangan).
  static List<String> languagesOf(List<DocTemplateCategory> categories) =>
      <String>{for (final c in categories) ...c.languages}.toList()..sort();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final languages = languagesOf(ref.watch(docCategoriesProvider).value ?? const []);
    if (languages.length < 2) return const SizedBox.shrink();
    final current = ref.watch(docCatalogFilterProvider.select((f) => f.language));
    final label = current.isEmpty ? l.documentsAllLanguages : docLanguageLabel(l, current);
    Future<void> pick() async {
      final v = await showSelectSheet<String>(
        context,
        title: l.documentsCatalogLanguage,
        selected: current,
        options: [
          SelectOption(value: '', label: l.documentsAllLanguages),
          for (final code in languages) SelectOption(value: code, label: docLanguageLabel(l, code)),
        ],
      );
      if (v != null) ref.read(docCatalogFilterProvider.notifier).setLanguage(v);
    }

    return Semantics(
      button: true,
      label: '${l.documentsCatalogLanguage}: $label',
      excludeSemantics: true,
      child: InkWell(
        onTap: pick,
        borderRadius: BorderRadius.circular(12),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(AppIcons.language, size: 18, color: cs.primary),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    label,
                    style: theme.textTheme.labelLarge?.copyWith(color: cs.primary, fontWeight: FontWeight.w600),
                  ),
                ),
                const SizedBox(width: 2),
                Icon(AppIcons.expand, size: 16, color: cs.primary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Yo'nalishlar yuklanayotganda: kapsulalar shaklidagi skelet — filtrning
/// o'zidek bitta qatorda (sig'maganlari ekran chetida kesiladi).
class _PillsSkeleton extends StatelessWidget {
  const _PillsSkeleton();

  @override
  Widget build(BuildContext context) {
    return const SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: NeverScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(16, 2, 16, 2),
      child: Row(
        children: [
          Skeleton(width: 92, height: 44, radius: 999),
          SizedBox(width: 8),
          Skeleton(width: 104, height: 44, radius: 999),
          SizedBox(width: 8),
          Skeleton(width: 98, height: 44, radius: 999),
          SizedBox(width: 8),
          Skeleton(width: 90, height: 44, radius: 999),
        ],
      ),
    );
  }
}
