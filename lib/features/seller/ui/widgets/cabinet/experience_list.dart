import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/category_node.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/experience_group.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/experience_item.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/service_category.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/reference_data.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/category_names.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/experience_card.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/merits/merit_category_row.dart';

/// Tajriba kartalari ([groups] — bir tur yoki bitta bo'lim): har biri
/// [ExperienceCard], orasida 12 pt. Kategoriya va yo'nalish nomlari
/// ro'yxatlardan (kech kelsa — o'zi yangilanadi), oldingi faoliyatda —
/// "Tashkilot".
class ExperienceList extends ConsumerWidget {
  const ExperienceList({
    super.key,
    required this.groups,
    required this.busy,
    required this.onEdit,
    required this.onCancel,
  });

  final List<ExperienceGroup> groups;
  final bool busy;
  final ValueChanged<ExperienceItem> onEdit;
  final ValueChanged<String> onCancel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final cats = ref.watch(serviceCategoriesProvider).value ?? const <ServiceCategory>[];
    final tree = ref.watch(categoryTreeProvider).value ?? const <CategoryNode>[];

    String head(ExperienceItem shown) {
      if (shown.kind == ExperienceItem.preAdvocateKind) return l.sellerCabinetPreOrg;
      final category = cats.where((c) => c.id == shown.categoryId).firstOrNull;
      return category != null
          ? categoryLabel(l, lang, slug: category.slug, title: category.title)
          : l.sellerCabinetExpNoCategory;
    }

    String sub(ExperienceItem shown) => shown.kind == ExperienceItem.preAdvocateKind
        ? ''
        : meritSubcategoryName(l, tree, shown.categoryId, shown.subcategoryId);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, g) in groups.indexed) ...[
          if (i > 0) const SizedBox(height: 12),
          ExperienceCard(
            key: ValueKey(g.rootId),
            group: g,
            head: head(g.shown!),
            sub: sub(g.shown!),
            busy: busy,
            onEdit: onEdit,
            onCancel: onCancel,
          ),
        ],
      ],
    );
  }
}
