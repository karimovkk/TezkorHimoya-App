import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/app_button.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/empty_view.dart';
import 'package:tezkor_himoya_app/core/widgets/error_view.dart';
import 'package:tezkor_himoya_app/core/widgets/fade_slide_in.dart';
import 'package:tezkor_himoya_app/core/widgets/hint_fit.dart';
import 'package:tezkor_himoya_app/core/widgets/skeleton.dart';
import 'package:tezkor_himoya_app/core/widgets/motion_size.dart';
import 'package:tezkor_himoya_app/core/widgets/help_action.dart';

import 'package:tezkor_himoya_app/features/documents/data/models/doc_template_card.dart';
import 'package:tezkor_himoya_app/features/documents/logic/doc_catalog_controller.dart';
import 'package:tezkor_himoya_app/features/documents/logic/doc_catalog_filter.dart';
import 'package:tezkor_himoya_app/features/documents/logic/doc_categories_controller.dart';
import 'package:tezkor_himoya_app/features/documents/logic/doc_paged_state.dart';
import 'package:tezkor_himoya_app/features/documents/ui/widgets/doc_catalog_filters.dart';
import 'package:tezkor_himoya_app/features/documents/ui/widgets/doc_load_more.dart';
import 'package:tezkor_himoya_app/features/documents/ui/widgets/doc_my_documents_card.dart';
import 'package:tezkor_himoya_app/features/documents/ui/widgets/doc_template_tile.dart';

/// "Huquqiy hujjatlar" — shablonlar katalogi (2026-11-20, soddalashtirilgan;
/// foydalanuvchi: "dizaynlarini to'g'rilash, soddaroq qilish"):
///
/// - tepada qidiruv (300 ms kutib yuboriladi);
/// - "Yuridik hujjatlarim" kartasi — so'rovlar va tayyor fayllarga aniq kirish
///   (qidiruv paytida yig'iladi — natijalar klaviatura ustida ko'rinadi);
/// - "Hammasi" va yo'nalishlar — Buyurtmalar filtridagi kapsulalar;
/// - shablonlar soni (bittadan ko'p til bo'lsa — o'ngda til tanlagichi) va
///   shablon qatorlari: fonsiz bir rangli belgi, nom (2 qatorgacha, "…" yo'q),
///   bitta sokin qator — yo'nalish · til. Rangli chiplar yo'q;
/// - 4 holat: skelet, xato ("Qayta urinish"), bo'sh, ro'yxat (48 tadan
///   sahifalab, pastga yetganda keyingisi).
class DocumentsCatalogScreen extends ConsumerStatefulWidget {
  const DocumentsCatalogScreen({super.key});

  @override
  ConsumerState<DocumentsCatalogScreen> createState() => _DocumentsCatalogScreenState();
}

class _DocumentsCatalogScreenState extends ConsumerState<DocumentsCatalogScreen> {
  // Maydon filtrdagi qidiruv bilan boshlanadi (filtr ekrandan uzoqroq yashasa).
  late final _search = TextEditingController(text: ref.read(docCatalogFilterProvider).query);
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _onSearch(String text) {
    setState(() {});
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      if (mounted) ref.read(docCatalogFilterProvider.notifier).setQuery(text);
    });
  }

  void _clearSearch() {
    _debounce?.cancel();
    _search.clear();
    setState(() {});
    ref.read(docCatalogFilterProvider.notifier).setQuery('');
  }

  Future<void> _refresh(DocCatalogFilter filter) async {
    if (ref.read(docCategoriesProvider).hasError) ref.invalidate(docCategoriesProvider);
    try {
      await ref.read(docCatalogProvider(filter).notifier).refresh();
    } catch (e) {
      if (mounted) showErrorSnack(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final filter = ref.watch(docCatalogFilterProvider);
    final catalog = ref.watch(docCatalogProvider(filter));
    final searching = _search.text.trim().isNotEmpty || filter.query.isNotEmpty;
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Scaffold(
      // Tor ekran va katta matnda sarlavha kesilmaydi — biroz kichrayadi.
      appBar: AppBar(
        actions: const [HelpAction()],
        title: FittedBox(fit: BoxFit.scaleDown, child: Text(l.documentsTitle, maxLines: 1)),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: _SearchField(controller: _search, onChanged: _onSearch, onClear: _clearSearch),
          ),
          Expanded(
            child: RefreshIndicator.adaptive(
              onRefresh: () => _refresh(filter),
              child: NotificationListener<ScrollNotification>(
                onNotification: (n) {
                  final s = catalog.value;
                  if (n.depth == 0 &&
                      s != null &&
                      n.metrics.extentAfter < 400 &&
                      s.hasMore &&
                      !s.loadingMore &&
                      s.moreError == null) {
                    unawaited(ref.read(docCatalogProvider(filter).notifier).loadMore());
                  }
                  return false;
                },
                child: CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                  slivers: [
                    SliverToBoxAdapter(
                      child: MotionSize(
                        duration: const Duration(milliseconds: 240),
                        child: searching
                            ? const SizedBox(width: double.infinity)
                            : const FadeSlideIn(
                                child: Padding(
                                  padding: EdgeInsets.fromLTRB(16, 0, 16, 14),
                                  child: DocMyDocumentsCard(),
                                ),
                              ),
                      ),
                    ),
                    const SliverToBoxAdapter(child: DocCatalogFilters()),
                    ..._results(context, filter, catalog),
                    SliverToBoxAdapter(child: SizedBox(height: 24 + bottom)),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Shablonlar qismi: 4 holat (skelet, xato, bo'sh, ro'yxat).
  List<Widget> _results(
    BuildContext context,
    DocCatalogFilter filter,
    AsyncValue<DocPagedState<DocTemplateCard>> catalog,
  ) {
    final l = AppLocalizations.of(context);
    return catalog.when(
      skipLoadingOnRefresh: true,
      skipLoadingOnReload: true,
      loading: () => [
        const SliverToBoxAdapter(child: _ResultsHeader(loading: true)),
        const SliverPadding(
          padding: EdgeInsets.symmetric(horizontal: 16),
          sliver: SliverToBoxAdapter(child: _RowsSkeleton()),
        ),
      ],
      error: (e, _) => [
        SliverFillRemaining(
          hasScrollBody: false,
          child: ErrorView(error: e, onRetry: () => ref.invalidate(docCatalogProvider(filter))),
        ),
      ],
      data: (s) {
        if (s.items.isEmpty) {
          return [
            const SliverToBoxAdapter(child: _ResultsHeader()),
            SliverFillRemaining(
              hasScrollBody: false,
              child: filter.query.isNotEmpty
                  ? EmptyView(
                      icon: AppIcons.duoSearch,
                      title: l.documentsNoMatch(filter.query),
                      message: l.documentsNoMatchText,
                      action: AppButton(
                        label: l.documentsClearSearch,
                        icon: AppIcons.close,
                        kind: AppButtonKind.tonal,
                        expand: false,
                        wrapLabel: true,
                        onPressed: _clearSearch,
                      ),
                    )
                  : EmptyView(
                      icon: AppIcons.duoDocument,
                      title: l.documentsEmptyCategory,
                      message: l.documentsEmptyCategoryText,
                    ),
            ),
          ];
        }
        final notifier = ref.read(docCatalogProvider(filter).notifier);
        return [
          SliverToBoxAdapter(child: _ResultsHeader(total: s.total)),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverList.separated(
              itemCount: s.items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, i) {
                final card = s.items[i];
                final tile = DocTemplateTile(card: card, onTap: () => context.push(Routes.documentTemplate(card.id)));
                // Birinchi ekrandagi qatorlar ketma-ket chiqadi (ko'pi bilan 6 ta).
                return i < 6
                    ? FadeSlideIn(
                        key: ValueKey('tpl-${card.id}'),
                        delay: Duration(milliseconds: 40 * i),
                        child: tile,
                      )
                    : KeyedSubtree(key: ValueKey('tpl-${card.id}'), child: tile);
              },
            ),
          ),
          SliverToBoxAdapter(
            child: DocLoadMore(loading: s.loadingMore, failed: s.moreError != null, onRetry: notifier.loadMore),
          ),
        ];
      },
    );
  }
}

/// Natijalar sarlavhasi: shablonlar soni (yuklanayotganda — skelet; natija
/// bo'lmasa — yo'q) va o'ngda til tanlagichi (bittadan ko'p til bo'lsa).
class _ResultsHeader extends StatelessWidget {
  const _ResultsHeader({this.total, this.loading = false});

  /// null — son ko'rsatilmaydi.
  final int? total;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final n = total;
    final count = n == null
        ? (loading ? const Skeleton(width: 110, height: 16) : null)
        : Text(l.documentsTemplatesCount(n), style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700));
    // Son chapda, til tanlagichi o'ngda; bir qatorga sig'masa (tor ekran, katta matn) — tanlagich ostida.
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 10, 6),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          children: [?count, const DocLanguageButton()],
        ),
      ),
    );
  }
}

/// Shablonlar yuklanayotganda: qatorlar shaklidagi skelet.
class _RowsSkeleton extends StatelessWidget {
  const _RowsSkeleton();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < 5; i++) ...[
          if (i > 0) const SizedBox(height: 10),
          AppCard(
            padding: const EdgeInsets.fromLTRB(12, 14, 16, 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Skeleton(width: 40, height: 40, radius: 12),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Skeleton(height: 14),
                      const SizedBox(height: 8),
                      Skeleton(width: i.isEven ? 190 : 140, height: 14),
                      const SizedBox(height: 10),
                      const Skeleton(width: 150, height: 11),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// Yumaloq qidiruv maydoni: yorug' temada oq, yumshoq soyali; yozilganda
/// "tozalash" tugmasi chiqadi.
class _SearchField extends StatelessWidget {
  const _SearchField({required this.controller, required this.onChanged, required this.onClear});

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final radius = BorderRadius.circular(16);
    OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
      borderRadius: radius,
      borderSide: BorderSide(color: c, width: w),
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: dark
            ? null
            : [BoxShadow(color: cs.shadow.withValues(alpha: 0.05), blurRadius: 16, offset: const Offset(0, 5))],
      ),
      child: LayoutBuilder(builder: (context, c) => _field(context, c.maxWidth, l, cs, dark, border)),
    );
  }

  Widget _field(
    BuildContext context,
    double width,
    AppLocalizations l,
    ColorScheme cs,
    bool dark,
    OutlineInputBorder Function(Color c, [double w]) border,
  ) {
    // Yo'riqnoma "…" bilan kesilmaydi: maydonga sig'adigan eng uzun varianti
    // (chapda lupa — 48 pt, o'ngda tozalash tugmasi joyi — 48 pt).
    final hint = HintFit.of(
      context,
      variants: [l.documentsSearchHint, l.documentsCatalogSearchShort, l.commonSearch],
      width: width - 48 - 48,
      style: Theme.of(context).textTheme.bodyLarge,
    );
    return TextField(
      controller: controller,
      onChanged: onChanged,
      maxLength: 120,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: hint.text,
        hintStyle: hint.style?.copyWith(
          color: Theme.of(context).inputDecorationTheme.hintStyle?.color ?? cs.onSurfaceVariant,
        ),
        hintMaxLines: 1,
        counterText: '',
        filled: true,
        fillColor: dark ? cs.surfaceContainerLow : cs.surface,
        contentPadding: const EdgeInsets.symmetric(vertical: 14),
        prefixIcon: const Icon(AppIcons.search, size: 20),
        suffixIcon: controller.text.isEmpty
            ? null
            : IconButton(
                tooltip: l.documentsClearSearch,
                icon: const Icon(AppIcons.close, size: 18),
                onPressed: onClear,
              ),
        border: border(dark ? cs.outlineVariant : cs.surface),
        enabledBorder: border(dark ? cs.outlineVariant : cs.surface),
        focusedBorder: border(cs.primary, 1.4),
      ),
    );
  }
}
