// Filtrlar oynasi ko'rinishi: flutter test test_preview/lawyers_filter_preview_test.dart
// → build/previews/filter_*.png
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/market_list_page.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/service_category.dart';
import 'package:tezkor_himoya_app/features/lawyers/logic/lawyers_filter.dart';
import 'package:tezkor_himoya_app/features/lawyers/logic/seller_filter.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/lawyers_labels.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/widgets/lawyers_filter_sheet.dart';

import 'fakes/lawyers_catalog_fakes.dart';
import 'fakes/lawyers_fakes.dart';
import 'preview_harness.dart';

/// Ochilishi bilan filtrlar oynasini ko'rsatadigan sahifa.
class _Host extends StatefulWidget {
  const _Host({required this.page, required this.initial, required this.withCategories});

  final MarketListPage page;
  final LawyersFilter initial;
  final bool withCategories;

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final l = AppLocalizations.of(context);
      final cats = ServiceCategory.visible(ServiceCategory.listFromJson(previewServiceCategories));
      LawyersFilterSheet.show(
        context,
        initial: widget.initial,
        countOf: (f) => filterSellers(items: widget.page.items, filter: f, aiHit: null, labels: sellerLabels(l)).length,
        sellerTypes: sellerTypeOptions(widget.page.items, widget.page.meta),
        languages: languageOptions(widget.page.items, widget.page.meta),
        categories: widget.withCategories
            ? [
                for (final c in cats)
                  if (!c.isSos) (value: c.id, label: serverText(context, c.title)),
              ]
            : const [],
      );
    });
  }

  @override
  Widget build(BuildContext context) => const Scaffold(body: SizedBox.expand());
}

void main() {
  setUpAll(loadPreviewFonts);

  testWidgets('filter sheet: specialists (light, 393 pt, a few filters selected)', (tester) async {
    final page = await PreviewLawyersRepository().sellers(offset: 0, sort: 'recommended', includeMeta: true);
    final initial = LawyersFilter(
      sellerType: 'advokat',
      category: previewCategoryId('oila_nikoh_va_ajrashish'),
      region: 'tashkent',
    );
    await savePreview(
      tester,
      'filter_light',
      _Host(page: page, initial: initial, withCategories: true),
      size: const Size(393, 1300),
    );
    await captureCurrent(tester, 'filter_light');
  });

  testWidgets('filter sheet: inside a category (dark, ru) — no area row', (tester) async {
    final page = await PreviewLawyersRepository().sellers(offset: 0, sort: 'recommended', includeMeta: true);
    await savePreview(
      tester,
      'filter_category_dark_ru',
      _Host(
        page: page,
        initial: LawyersFilter(category: previewCategoryId('oila_nikoh_va_ajrashish'), language: 'ru'),
        withCategories: false,
      ),
      lang: 'ru',
      dark: true,
      size: const Size(393, 1300),
    );
    await captureCurrent(tester, 'filter_category_dark_ru');
  });
}
