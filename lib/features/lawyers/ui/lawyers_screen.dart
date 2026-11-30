import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/router/redirect.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/chats_button.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/empty_view.dart';
import 'package:tezkor_himoya_app/core/widgets/error_view.dart';
import 'package:tezkor_himoya_app/core/widgets/fade_slide_in.dart';
import 'package:tezkor_himoya_app/core/widgets/service_grid.dart';
import 'package:tezkor_himoya_app/core/widgets/skeleton.dart';
import 'package:tezkor_himoya_app/core/widgets/help_action.dart';

import 'package:tezkor_himoya_app/features/lawyers/data/models/category_row.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/market_ai_match.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/market_ai_result.dart';
import 'package:tezkor_himoya_app/features/lawyers/data/models/service_category.dart';
import 'package:tezkor_himoya_app/features/lawyers/logic/ai_search_controller.dart';
import 'package:tezkor_himoya_app/features/lawyers/logic/area_services.dart';
import 'package:tezkor_himoya_app/features/lawyers/logic/category_catalog_provider.dart';
import 'package:tezkor_himoya_app/features/lawyers/logic/category_tree_provider.dart';
import 'package:tezkor_himoya_app/features/lawyers/logic/duty_services.dart';
import 'package:tezkor_himoya_app/features/lawyers/logic/lawyers_controller.dart';
import 'package:tezkor_himoya_app/features/lawyers/logic/lawyers_filter.dart';
import 'package:tezkor_himoya_app/features/lawyers/logic/lawyers_filter_controller.dart';
import 'package:tezkor_himoya_app/features/lawyers/logic/legal_areas.dart';
import 'package:tezkor_himoya_app/features/lawyers/logic/seller_filter.dart';
import 'package:tezkor_himoya_app/features/lawyers/logic/service_categories_provider.dart';
import 'package:tezkor_himoya_app/features/lawyers/logic/service_offers.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/lawyers_labels.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/lawyers_style.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/widgets/active_filters_row.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/widgets/ai_search_status.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/widgets/area_service_tile.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/widgets/category_header.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/widgets/lawyers_filter_sheet.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/widgets/lawyers_search_header.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/widgets/seller_card.dart';
import 'package:tezkor_himoya_app/features/lawyers/ui/widgets/seller_card_skeleton.dart';

/// Sahifa ko'rinishi.
enum _View {
  /// Kartalar: "Tezkor navbatchi advokat", backend kategoriyalari, "Barcha mutaxassislar".
  grid,

  /// Tanlangan kategoriya (yoki zaxira yo'nalish) xizmatlari.
  category,

  /// Mutaxassislar ro'yxati (qidiruv, filtrlar, "Barcha mutaxassislar").
  specialists,
}

/// "Xizmatlar" (mijoz menyusi, tab ildizi).
///
/// - **Kartalar (2026-11-18, foydalanuvchi qarori):** qidiruv va filtr bo'sh
///   bo'lsa — "Xizmatlar" uslubidagi kartalar: birinchi "Tezkor navbatchi
///   advokat" (ajratilgan, `Routes.urgent`), keyin backend kategoriyalari
///   (`GET /marketplace/service-categories`, 33 ta, belgisi —
///   `assets/images/categories/<kalit>.png`), oxirida "Barcha mutaxassislar".
///   SOS kategoriyasi — SOS sahifasi.
/// - **Kategoriya:** boshida kategoriya nomi va tavsifi, ostida shu
///   kategoriyadagi xizmatlar — katalogdan (`services_url`, 2026-11-21:
///   birinchi 100 mutaxassisga bog'liq emas), yuklangan takliflar bilan
///   boyitilgan (mutaxassislar soni; taklif yo'q — "Mutaxassisni Tezkor
///   Himoya tanlaydi"). Katalog yuklanayotganda yoki xatoda — takliflardan
///   yig'ilgan ro'yxat (aniq a'zolik — `category_id`). Xizmat bosilsa —
///   xizmat sahifasi (`Routes.serviceDetail`): muddat, hujjatlar va shu
///   xizmatni ko'rsatadigan mutaxassislar (faqat ma'lumot); "Mutaxassislar" —
///   shu kategoriyadagi mutaxassislar.
/// - **Mutaxassislar:** `GET /marketplace/lawyers` (100 tadan,
///   `sort=recommended`, `include_meta` faqat birinchi sahifada; faqat
///   tasdiqlanganlar). Filtr va matn qidiruvi — mijoz tomonda (web kabi);
///   AI qidiruv (`POST /marketplace/ai-search`, 3+ belgi, 500 ms kutib)
///   ro'yxatni toraytiradi va AI tartibida ko'rsatadi.
/// - Orqaga (sarlavhadagi tugma va tizim "orqaga"si) — bir qadam: qidiruv →
///   tanlangan xizmat → mutaxassislar → kartalar.
/// - Bosh sahifadan parametrlar: `?q=&area=&category=&region=&type=&view=`
///   (`view=all` — barcha mutaxassislar, `view=areas` — kartalar, `category` —
///   kategoriya kaliti; topilmasa `area` — yo'nalish so'zlari bo'yicha).
class LawyersScreen extends ConsumerStatefulWidget {
  const LawyersScreen({super.key});

  @override
  ConsumerState<LawyersScreen> createState() => _LawyersScreenState();
}

class _LawyersScreenState extends ConsumerState<LawyersScreen> {
  final _search = TextEditingController();
  Timer? _debounce;
  bool _linkPending = false;

  /// Mutaxassislar ro'yxati ochiq ("Barcha mutaxassislar", kategoriyadagi
  /// "Mutaxassislar" yoki filtrlar oynasi).
  bool _browse = false;

  /// Havola qo'llanayotganda filtr tinglovchisi AI qidiruvni qayta ishga tushirmaydi.
  bool _applyingLink = false;

  /// Havoladagi kategoriya kaliti: kategoriyalar yuklangach qo'llanadi.
  String _pendingCategory = '';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _checkLink();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  /// URL parametrlarini (bosh sahifadan) bir marta qo'llaydi, keyin yo'lni
  /// parametrsiz holatga qaytaradi — keyingi bosish yana qo'llanadi.
  void _checkLink() {
    Map<String, String> params;
    try {
      params = GoRouterState.of(context).uri.queryParameters;
    } catch (_) {
      return;
    }
    if (params.isEmpty || _linkPending) return;
    _linkPending = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _linkPending = false;
      if (!mounted) return;
      _applyingLink = true;
      ref.read(lawyersFilterProvider.notifier).applyLink(params);
      _applyingLink = false;
      setState(() {
        // `view=all` — darhol barcha mutaxassislar (bosh sahifadagi "Mutaxassislar");
        // `view=areas` yoki boshqa havola — kartalar / kategoriya / filtr natijasi.
        _browse = params['view'] == 'all';
        _pendingCategory = (params['category'] ?? '').trim();
      });
      final f = ref.read(lawyersFilterProvider);
      final q = f.query;
      _search.text = q;
      ref.read(aiSearchProvider.notifier).clear();
      // Hudud bor va ro'yxat hali yuklanmagan: AI qidiruvni ro'yxat tinglovchisi
      // bir marta ishga tushiradi (ikki so'rov emas).
      final listReady = ref.read(lawyersListProvider).hasValue;
      if (q.length >= AiSearchController.minLength && (listReady || f.region.isEmpty)) _runAi(q);
      context.go(Routes.lawyers);
      _resolvePending();
    });
  }

  /// Havoladagi kategoriya kaliti → kategoriya (slug'dagi xesh muhim emas).
  /// Kategoriyalar yuklanmasa yoki kalit topilmasa — havoladagi yo'nalish
  /// (kalit so'zlar bo'yicha, avvalgi yo'l) qoladi; SOS — SOS sahifasi.
  void _resolvePending() {
    final key = _pendingCategory;
    if (key.isEmpty || !mounted) return;
    final cats = ref.read(serviceCategoriesProvider);
    if (!cats.hasValue && !cats.hasError) return;
    ServiceCategory? hit;
    for (final c in cats.value ?? const <ServiceCategory>[]) {
      if (c.key == key) {
        hit = c;
        break;
      }
    }
    setState(() => _pendingCategory = '');
    if (hit == null) return;
    final filters = ref.read(lawyersFilterProvider.notifier);
    final f = ref.read(lawyersFilterProvider);
    if (hit.isSos) {
      filters.set(f.copyWith(area: ''));
      context.push(Routes.sos);
      return;
    }
    filters.set(f.copyWith(category: hit.id, area: '', service: ''));
  }

  _View _viewOf(LawyersFilter f) {
    if (_pendingCategory.isNotEmpty) return _View.category;
    if (_browse || f.query.trim().isNotEmpty || f.service.isNotEmpty) return _View.specialists;
    if (f.category.isNotEmpty || LegalArea.byKey(f.area) != null) return _View.category;
    if (f.activeCount > 0) return _View.specialists;
    return _View.grid;
  }

  /// AI qidiruv: hudud — kalit (2026-11-21 dan backend `region` ni kalit
  /// sifatida saqlaydi va qabul qiladi; avval yuklangan sotuvchining xom matni
  /// yuborilardi).
  void _runAi(String text) {
    final f = ref.read(lawyersFilterProvider);
    unawaited(ref.read(aiSearchProvider.notifier).run(text, region: f.region, sellerType: f.sellerType));
  }

  void _onQueryChanged(String text) {
    ref.read(lawyersFilterProvider.notifier).setQuery(text);
    _debounce?.cancel();
    final q = text.trim();
    if (q.length < AiSearchController.minLength) {
      ref.read(aiSearchProvider.notifier).clear();
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 500), () {
      if (mounted) _runAi(q);
    });
  }

  void _onSubmitted(String text) {
    _debounce?.cancel();
    final q = text.trim();
    if (q.length >= AiSearchController.minLength) _runAi(q);
  }

  void _clearQuery() {
    _search.clear();
    _onQueryChanged('');
  }

  Future<void> _refresh() async {
    try {
      await ref.read(lawyersListProvider.notifier).refresh();
    } catch (e) {
      if (mounted) showErrorSnack(context, e);
    }
  }

  /// Kategoriya sahifasini tortib yangilash: katalog va mutaxassislar ro'yxati.
  Future<void> _refreshCategory(String categoryId) async {
    if (categoryId.isNotEmpty) ref.invalidate(categoryCatalogProvider(categoryId));
    await _refresh();
  }

  Future<void> _refreshCategories() async {
    ref.invalidate(serviceCategoriesProvider);
    ref.invalidate(dutyServiceKindsProvider);
    try {
      await ref.read(serviceCategoriesProvider.future);
    } catch (_) {
      // Xato holati sahifaning o'zida ko'rsatiladi.
    }
  }

  Future<void> _loadMore() async {
    try {
      await ref.read(lawyersListProvider.notifier).loadMore();
    } catch (e) {
      if (mounted) showErrorSnack(context, e);
    }
  }

  /// Bir qadam orqaga: qidiruv → tanlangan xizmat → kategoriya mutaxassislari →
  /// kategoriya xizmatlari → kartalar. Har bosish ko'rinishni o'zgartiradi
  /// (filtrlangan ro'yxatdan — to'g'ri kartalarga).
  void _back() {
    final f = ref.read(lawyersFilterProvider);
    if (f.query.trim().isNotEmpty) {
      _clearQuery();
    } else if (f.service.isNotEmpty) {
      ref.read(lawyersFilterProvider.notifier).setService('');
    } else if (_browse && (f.category.isNotEmpty || LegalArea.byKey(f.area) != null)) {
      setState(() => _browse = false);
    } else {
      _resetAll();
    }
  }

  void _resetAll() {
    setState(() => _browse = false);
    _search.clear();
    _debounce?.cancel();
    ref.read(lawyersFilterProvider.notifier).clearAll();
    ref.read(aiSearchProvider.notifier).clear();
  }

  void _openCategory(ServiceCategory c) {
    if (c.isSos) {
      // Shoshilinch yordam — o'z sahifasi.
      context.push(Routes.sos);
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _browse = false);
    ref.read(lawyersFilterProvider.notifier).set(const LawyersFilter().copyWith(category: c.id));
  }

  /// Kategoriya xizmatlari ([f] dagi boshqa filtrlar mutaxassislarga qo'llanadi;
  /// xizmat sahifasidagi takliflar ham shu qoida bilan — `filteredServiceOffers`).
  /// Katalog o'qilgan bo'lsa — u asos ([withCatalog]): mutaxassisga tegishli
  /// filtrlar (hudud, tur, til, baho, tajriba) — faqat taklif qilinganlarga.
  List<AreaService> _servicesOf(LawyersListState? state, LawyersFilter f, List<CategoryRow> treeRows) {
    if (state == null) return const [];
    final sellers = serviceSellers(
      items: state.items,
      filter: f,
      labels: sellerLabels(AppLocalizations.of(context)),
      treeRows: treeRows,
    );
    final options = serviceOptions(state.items, state.meta, treeRows);
    final ids = categorySetOf(f.category, treeRows);
    if (ids != null) {
      final offered = categoryServices(sellers: sellers, options: options, categoryIds: ids);
      final catalog = ref.read(categoryCatalogProvider(f.category)).value;
      if (catalog == null) return offered;
      final sellerFilters =
          f.region.isNotEmpty ||
          f.sellerType.isNotEmpty ||
          f.language.isNotEmpty ||
          (num.tryParse(f.minRating) ?? 0) > 0 ||
          (num.tryParse(f.minExp) ?? 0) > 0;
      return withCatalog(offered: offered, catalog: catalog, offeredOnly: sellerFilters);
    }
    final area = LegalArea.byKey(f.area);
    if (area == null) return const [];
    return areaServices(sellers: sellers, options: options, treeRows: treeRows, area: area);
  }

  List<FilterOption> _categoryChoices(List<ServiceCategory> cats, LawyersListState? state, List<CategoryRow> rows) {
    final l = AppLocalizations.of(context);
    if (cats.isNotEmpty) {
      // SOS — alohida sahifa (kartadagidek), filtr varianti emas.
      return [
        for (final c in cats)
          if (!c.isSos) (value: c.id, label: _title(c)),
      ];
    }
    return [
      for (final c in categoryOptions(state?.items ?? const [], state?.meta, rows))
        (value: c.id, label: serverText(context, categoryOptionLabel(l, c))),
    ];
  }

  Future<void> _openSheet(
    LawyersFilter filter,
    _View view,
    List<ServiceCategory> cats,
    List<CategoryRow> treeRows,
  ) async {
    FocusScope.of(context).unfocus();
    final l = AppLocalizations.of(context);
    final state = ref.read(lawyersListProvider).value;
    final items = state?.items ?? const [];
    final ai = aiHitFor(ref.read(aiSearchProvider).result, filter.query);
    final inCategory = view == _View.category;
    final next = await LawyersFilterSheet.show(
      context,
      initial: filter,
      countOf: (f) => inCategory
          ? _servicesOf(state, f, treeRows).length
          : filterSellers(items: items, filter: f, aiHit: ai, labels: sellerLabels(l), treeRows: treeRows).length,
      sellerTypes: sellerTypeOptions(items, state?.meta),
      languages: languageOptions(items, state?.meta),
      // Kategoriya sahifasida yo'nalish tanlangan — oynada takrorlanmaydi.
      categories: inCategory ? const [] : _categoryChoices(cats, state, treeRows),
    );
    if (next == null || !mounted) return;
    // Kartalar yoki ro'yxatdan qo'llangan filtr — mutaxassislar ro'yxati
    // (yo'nalish tanlansa ham xizmatlarga o'tib ketmaydi).
    if (!inCategory) setState(() => _browse = true);
    ref.read(lawyersFilterProvider.notifier).set(next);
  }

  /// Kategoriya nomi: backend tarjimasi (`title_i18n`), bo'lmasa nomi — ilova yozuvida.
  String _title(ServiceCategory c) => serverI18n(context, c.titleI18n, c.title);

  /// Tanlangan kategoriya nomi (ID → nom, ilova yozuvida).
  String _categoryName(String id, List<ServiceCategory> cats, List<CategoryRow> treeRows) {
    for (final c in cats) {
      if (c.id == id) return _title(c);
    }
    final l = AppLocalizations.of(context);
    final list = ref.read(lawyersListProvider).value;
    for (final c in categoryOptions(list?.items ?? const [], list?.meta, treeRows)) {
      if (c.id == id) return serverText(context, categoryOptionLabel(l, c));
    }
    return id;
  }

  /// Tanlangan xizmat nomi (ID → nom): AI taklif qilganlari ham.
  String _serviceName(String id, List<CategoryRow> treeRows) {
    final list = ref.read(lawyersListProvider).value;
    for (final s in [
      ...?ref.read(aiSearchProvider).result?.suggestedServices,
      ...serviceOptions(list?.items ?? const [], list?.meta, treeRows),
    ]) {
      if (s.id == id && s.title.isNotEmpty) return serverText(context, s.title);
    }
    return id;
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final listAsync = ref.watch(lawyersListProvider);
    final filter = ref.watch(lawyersFilterProvider);
    final aiState = ref.watch(aiSearchProvider);
    final aiOn = ref.watch(marketAiAvailableProvider);
    final treeRows = ref.watch(categoryRowsProvider).value ?? const <CategoryRow>[];
    final catsAsync = ref.watch(serviceCategoriesProvider);
    final cats = catsAsync.value ?? const <ServiceCategory>[];

    // Havoladagi kategoriya — kategoriyalar yuklangach.
    ref.listen(serviceCategoriesProvider, (_, _) => _resolvePending());

    // Hudud yoki tur o'zgarsa AI qidiruv shu shartlar bilan qayta ishlaydi (web kabi).
    ref.listen(lawyersFilterProvider, (prev, next) {
      if (_applyingLink || prev == null || (prev.region == next.region && prev.sellerType == next.sellerType)) return;
      final q = next.query.trim();
      if (q.length >= AiSearchController.minLength) {
        _debounce?.cancel();
        _debounce = Timer(const Duration(milliseconds: 500), () {
          if (mounted) _runAi(q);
        });
      }
    });

    // Ro'yxat birinchi marta yuklanganda AI qidiruv tanlangan hudud bilan
    // qayta ishlaydi (hudud — kalit; tartib avvalgidek, so'rov bitta).
    ref.listen(lawyersListProvider, (prev, next) {
      final f = ref.read(lawyersFilterProvider);
      final q = f.query.trim();
      if (prev?.hasValue != true && next.hasValue && f.region.isNotEmpty && q.length >= AiSearchController.minLength) {
        _runAi(q);
      }
    });

    final view = _viewOf(filter);
    // Har ko'rinish o'z aylantirish holati bilan: kartalardagi pastroq kategoriya
    // bosilsa, uning sahifasi tepadan ochiladi (bitta ListView qayta ishlatilmaydi);
    // kartalarga qaytilganda ular turgan joyidan davom etadi (PageStorageKey).
    final Widget body = switch (view) {
      _View.grid => _grid(context, catsAsync),
      _View.category => KeyedSubtree(
        key: ValueKey('category:${filter.category}:${filter.area}:$_pendingCategory'),
        child: _categoryView(context, listAsync, filter, cats, treeRows),
      ),
      _View.specialists => KeyedSubtree(
        key: const ValueKey('specialists'),
        child: _specialists(context, listAsync, filter, aiState, aiOn, cats, treeRows),
      ),
    };
    return PopScope(
      canPop: view == _View.grid,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Scaffold(
        appBar: AppBar(
          centerTitle: false,
          automaticallyImplyLeading: false,
          leading: view == _View.grid ? null : BackButton(onPressed: _back),
          titleSpacing: view == _View.grid ? null : 0,
          title: Text(view == _View.specialists ? l.lawyersSpecialistsTitle : l.lawyersServicesTitle),
          actions: const [ChatsButton(), SizedBox(width: 8), HelpAction()],
          bottom: LawyersSearchHeader(
            controller: _search,
            aiOn: aiOn,
            hasQuery: filter.query.isNotEmpty,
            filterCount: filter.sheetCount(withCategory: view != _View.category),
            onChanged: _onQueryChanged,
            onSubmitted: _onSubmitted,
            onClear: _clearQuery,
            onFilters: () => _openSheet(filter, view, cats, treeRows),
          ),
        ),
        body: body,
      ),
    );
  }

  // ── Kartalar ──────────────────────────────────────────────────────────

  Widget _grid(BuildContext context, AsyncValue<List<ServiceCategory>> catsAsync) {
    final l = AppLocalizations.of(context);
    final session = ref.watch(sessionProvider);
    bool allowed(String route) => appRedirect(session: session, consentRequired: false, path: route) == null;
    final urgent = ServiceItem(
      key: const ValueKey('service-urgent'),
      label: l.lawyersDutyLawyer,
      image: legalAreaImage('urgent'),
      icon: AppIcons.duoBolt,
      badge: l.lawyersDutyBadge,
      accent: true,
      onTap: () => context.push(Routes.urgent),
    );
    final all = ServiceItem(
      key: const ValueKey('category-all'),
      label: l.lawyersAllSpecialists,
      image: legalAreaImage('specialists'),
      icon: AppIcons.duoUsers,
      onTap: () => setState(() => _browse = true),
    );
    // Tezkor navbatchi advokat xizmatlari — uning kartasidan keyin, "Navbatchi
    // advokat" yozuvi bilan (katalogda yo'q xizmat ko'rsatilmaydi).
    final dutyKinds = ref.watch(dutyServiceKindsProvider).value;
    final duty = [
      if (allowed(Routes.urgent))
        for (final s in DutyService.values)
          if (s.kindIn(dutyKinds) case final kind?)
            ServiceItem(
              key: ValueKey('duty-${s.name}'),
              label: s.label(l),
              caption: l.urgentDutyMark,
              image: s.image,
              icon: s.icon,
              onTap: () => context.push(Routes.urgentNew(kind)),
            ),
    ];
    final cats = catsAsync.value;
    final items = [
      if (allowed(Routes.urgent)) urgent,
      ...duty,
      for (final c in cats ?? const <ServiceCategory>[])
        if (!c.isSos || allowed(Routes.sos))
          ServiceItem(
            key: ValueKey('category-${c.key}'),
            label: _title(c),
            image: categoryImage(c.key),
            icon: categoryIcon(c.key),
            onTap: () => _openCategory(c),
          ),
      all,
    ];
    final Widget content;
    if (cats != null) {
      content = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ServiceGrid(items: items, labelLines: 3, maxLabelLines: 4),
          if (cats.isEmpty) EmptyView(icon: AppIcons.duoFolder, message: l.lawyersCategoriesEmpty),
        ],
      );
    } else if (catsAsync.hasError) {
      content = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ServiceGrid(items: [if (allowed(Routes.urgent)) urgent, ...duty, all], labelLines: 3, maxLabelLines: 4),
          ErrorView(error: catsAsync.error, onRetry: () => ref.invalidate(serviceCategoriesProvider)),
        ],
      );
    } else {
      content = const _GridSkeleton();
    }
    return RefreshIndicator.adaptive(
      onRefresh: _refreshCategories,
      child: ListView(
        key: const PageStorageKey('lawyers-grid'),
        physics: const AlwaysScrollableScrollPhysics(),
        // iOS'da kontent shisha menyu ostidan o'tadi: oxiri uning ustida tugaydi.
        padding: EdgeInsets.fromLTRB(16, 4, 16, 24 + MediaQuery.paddingOf(context).bottom),
        children: [FadeSlideIn(child: content)],
      ),
    );
  }

  // ── Kategoriya xizmatlari ─────────────────────────────────────────────

  Widget _categoryView(
    BuildContext context,
    AsyncValue<LawyersListState> listAsync,
    LawyersFilter filter,
    List<ServiceCategory> cats,
    List<CategoryRow> treeRows,
  ) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final pending = _pendingCategory.isNotEmpty;

    // Boshi: kategoriya (backend nomi va tavsifi) yoki zaxira yo'nalish.
    ServiceCategory? category;
    for (final c in cats) {
      if (c.id == filter.category) category = c;
    }
    String treeSlug() {
      for (final r in treeRows) {
        if (r.node.id == filter.category) return r.node.slug;
      }
      return '';
    }

    final String image;
    final IconData icon;
    final Widget head;
    if (pending) {
      image = '';
      icon = AppIcons.duoScales;
      head = const _HeaderSkeleton();
    } else if (filter.category.isNotEmpty) {
      final key = category?.key ?? ServiceCategory.keyOf(treeSlug());
      image = categoryImage(key);
      icon = categoryIcon(key);
      head = CategoryHeader(
        title: category != null ? _title(category) : _categoryName(filter.category, cats, treeRows),
        description: category == null ? '' : serverI18n(context, category.descriptionI18n, category.description),
        image: image,
        icon: icon,
      );
    } else {
      image = legalAreaImage(filter.area);
      icon = legalAreaIcon(filter.area);
      head = CategoryHeader(title: legalAreaTitle(l, filter.area), description: '', image: image, icon: icon);
    }

    // Kategoriya katalogi (asos): kelganda ro'yxat qayta chiziladi; xatoda —
    // takliflardan yig'ilgan ro'yxat qoladi.
    if (filter.category.isNotEmpty && !pending) ref.watch(categoryCatalogProvider(filter.category));
    final extras = filter.sheetCount(withCategory: false) > 0;
    final tonal = FilledButton.styleFrom(
      minimumSize: const Size(0, 44),
      backgroundColor: cs.primary.withValues(alpha: theme.brightness == Brightness.dark ? 0.18 : 0.1),
      foregroundColor: cs.primary,
    );
    final children = <Widget>[
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
        child: FadeSlideIn(child: head),
      ),
    ];
    final state = pending ? null : listAsync.value;
    if (state != null) {
      final services = _servicesOf(state, filter, treeRows);
      if (extras) {
        children.add(
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: ActiveFiltersRow(
              filter: filter,
              includeCategory: false,
              onChanged: (f) => ref.read(lawyersFilterProvider.notifier).set(f),
              categoryName: (id) => _categoryName(id, cats, treeRows),
              serviceName: (id) => _serviceName(id, treeRows),
            ),
          ),
        );
      }
      children.add(
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 2, 8, 4),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 40),
            // Sig'sa bir qatorda (son chapda, tugma o'ngda); tor ekran va katta
            // matnda tugma keyingi qatorga o'tadi — son so'z o'rtasidan bo'linmaydi.
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              runSpacing: 2,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Text(
                    l.lawyersCardServicesCount(services.length),
                    style: theme.textTheme.labelLarge?.copyWith(color: cs.onSurfaceVariant),
                  ),
                ),
                // Shu yo'nalishdagi mutaxassislar (o'zi tanlamoqchi bo'lsa).
                TextButton.icon(
                  onPressed: () => setState(() => _browse = true),
                  icon: const Icon(AppIcons.people, size: 18),
                  label: Text(l.lawyersCategorySpecialists),
                ),
              ],
            ),
          ),
        ),
      );
      if (services.isEmpty) {
        children.add(
          EmptyView(
            icon: AppIcons.duoSearch,
            title: l.lawyersAreaNoServices,
            message: l.lawyersAreaNoServicesText,
            action: extras
                ? FilledButton.icon(
                    style: tonal,
                    onPressed: () =>
                        ref.read(lawyersFilterProvider.notifier).set(filter.clearedSheet(keepCategory: true)),
                    icon: const Icon(AppIcons.refresh, size: 18),
                    label: Text(l.lawyersFiltersReset),
                  )
                : FilledButton.icon(
                    style: tonal,
                    onPressed: () {
                      _resetAll();
                      setState(() => _browse = true);
                    },
                    icon: const Icon(AppIcons.people, size: 18),
                    label: Text(l.lawyersAllSpecialists),
                  ),
          ),
        );
      }
      for (var i = 0; i < services.length; i++) {
        final x = services[i];
        final tile = AreaServiceTile(
          item: x,
          image: image,
          icon: icon,
          // Bosilsa — xizmat sahifasi (faqat ma'lumot).
          onTap: () => context.push(Routes.serviceDetail(x.service.id)),
        );
        children.add(
          Padding(
            key: ValueKey('service-${x.service.id}'),
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: i < 6
                ? FadeSlideIn(
                    delay: Duration(milliseconds: 40 * math.min(i, 5)),
                    child: tile,
                  )
                : tile,
          ),
        );
      }
      children.add(const SizedBox(height: 28));
    } else if (!pending && listAsync.hasError) {
      children.add(ErrorView(error: listAsync.error, onRetry: () => ref.invalidate(lawyersListProvider)));
    } else {
      children.add(const _ServicesSkeleton());
    }
    return RefreshIndicator.adaptive(
      onRefresh: () => _refreshCategory(filter.category),
      child: ListView(physics: const AlwaysScrollableScrollPhysics(), children: children),
    );
  }

  // ── Mutaxassislar ─────────────────────────────────────────────────────

  Widget _specialists(
    BuildContext context,
    AsyncValue<LawyersListState> listAsync,
    LawyersFilter filter,
    AiSearchState aiState,
    bool aiOn,
    List<ServiceCategory> cats,
    List<CategoryRow> treeRows,
  ) {
    return listAsync.when(
      skipLoadingOnRefresh: true,
      skipLoadingOnReload: true,
      loading: () => const _ListSkeleton(),
      error: (e, _) => ErrorView(error: e, onRetry: () => ref.invalidate(lawyersListProvider)),
      data: (state) => _sellerResults(context, state, filter, aiState, aiOn, cats, treeRows),
    );
  }

  Widget _sellerResults(
    BuildContext context,
    LawyersListState state,
    LawyersFilter filter,
    AiSearchState aiState,
    bool aiOn,
    List<ServiceCategory> cats,
    List<CategoryRow> treeRows,
  ) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final query = filter.query.trim();
    final aiForQuery = aiOn && aiState.result?.query == query && query.isNotEmpty ? aiState.result : null;
    final MarketAiResult? aiHit = aiHitFor(aiForQuery, query);
    final thinking = aiOn && aiState.thinkingFor(query);
    final shown = filterSellers(
      items: state.items,
      filter: filter,
      aiHit: aiHit,
      labels: sellerLabels(l),
      treeRows: treeRows,
    );
    final matchOf = <String, MarketAiMatch>{for (final m in aiHit?.matches ?? const <MarketAiMatch>[]) m.userId: m};
    String categoryName(String id) => _categoryName(id, cats, treeRows);
    String serviceName(String id) => _serviceName(id, treeRows);
    final hasChips = ActiveFiltersRow.chipsOf(
      l,
      filter,
      lang: Localizations.localeOf(context).languageCode,
      categoryName: categoryName,
      serviceName: serviceName,
    ).isNotEmpty;
    final tonal = FilledButton.styleFrom(
      minimumSize: const Size(0, 44),
      backgroundColor: cs.primary.withValues(alpha: theme.brightness == Brightness.dark ? 0.18 : 0.1),
      foregroundColor: cs.primary,
    );

    final header = <Widget>[
      if (thinking || aiForQuery != null)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
          child: AiSearchStatus(
            thinking: thinking,
            result: aiForQuery,
            shownCount: shown.length,
            selectedService: filter.service,
            onService: (id) => ref.read(lawyersFilterProvider.notifier).setService(id),
          ),
        ),
      if (hasChips)
        Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: ActiveFiltersRow(
            filter: filter,
            onChanged: (f) => ref.read(lawyersFilterProvider.notifier).set(f),
            categoryName: categoryName,
            serviceName: serviceName,
          ),
        ),
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 2, 8, 4),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 40),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  l.lawyersCount(shown.length),
                  style: theme.textTheme.labelLarge?.copyWith(color: cs.onSurfaceVariant),
                ),
              ),
              if (filter.isFiltering)
                TextButton.icon(
                  onPressed: _resetAll,
                  icon: const Icon(AppIcons.close, size: 16),
                  label: Text(l.lawyersSearchClear),
                ),
            ],
          ),
        ),
      ),
    ];

    final footer = state.hasMore
        ? Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
            child: Center(
              child: state.loadingMore
                  ? const SizedBox.square(
                      dimension: 28,
                      child: CircularProgressIndicator(strokeWidth: 2.4, strokeCap: StrokeCap.round),
                    )
                  : FilledButton.icon(
                      style: tonal,
                      onPressed: _loadMore,
                      icon: const Icon(AppIcons.arrowDown, size: 18),
                      label: Text(l.lawyersLoadMore),
                    ),
            ),
          )
        : const SizedBox(height: 28);

    if (shown.isEmpty) {
      return RefreshIndicator.adaptive(
        onRefresh: _refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            ...header,
            const SizedBox(height: 12),
            EmptyView(
              icon: AppIcons.duoSearch,
              title: l.lawyersEmpty,
              message: query.isNotEmpty ? l.lawyersEmptyTextAi : l.lawyersEmptyText,
              action: filter.isFiltering
                  ? FilledButton.icon(
                      style: tonal,
                      onPressed: _resetAll,
                      icon: const Icon(AppIcons.refresh, size: 18),
                      label: Text(l.lawyersFiltersReset),
                    )
                  : null,
            ),
            footer,
          ],
        ),
      );
    }

    return RefreshIndicator.adaptive(
      onRefresh: _refresh,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: header.length + shown.length + 1,
        itemBuilder: (context, i) {
          if (i < header.length) return header[i];
          final at = i - header.length;
          if (at == shown.length) return footer;
          final s = shown[at];
          final card = SellerCard(seller: s, match: matchOf[s.userId], serviceId: filter.service);
          // Birinchi 6 ta karta ketma-ket yumshoq chiqadi; filtr o'zgarsa yangilari ham.
          return Padding(
            key: ValueKey(s.userId),
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: at < 6
                ? FadeSlideIn(
                    delay: Duration(milliseconds: 40 * math.min(at, 5)),
                    child: card,
                  )
                : card,
          );
        },
      ),
    );
  }
}

/// Kartalar yuklanmoqda: "Xizmatlar" kartalari shaklidagi skeletlar (3 ustun).
class _GridSkeleton extends StatelessWidget {
  const _GridSkeleton();

  @override
  Widget build(BuildContext context) {
    Widget card() => AppCard(
      padding: const EdgeInsets.fromLTRB(10, 18, 10, 14),
      child: Column(
        children: const [
          Skeleton(width: 44, height: 36, radius: 10),
          SizedBox(height: 12),
          Skeleton(width: 64, height: 10),
          SizedBox(height: 6),
          Skeleton(width: 44, height: 10),
        ],
      ),
    );
    return Column(
      children: [
        for (var r = 0; r < 4; r++) ...[
          if (r > 0) const SizedBox(height: 12),
          Row(
            children: [
              for (var c = 0; c < 3; c++) ...[if (c > 0) const SizedBox(width: 12), Expanded(child: card())],
            ],
          ),
        ],
      ],
    );
  }
}

/// Kategoriya boshi yuklanmoqda (havoladagi kategoriya hali topilmagan).
class _HeaderSkeleton extends StatelessWidget {
  const _HeaderSkeleton();

  @override
  Widget build(BuildContext context) => const AppCard(
    child: Row(
      children: [
        Skeleton(width: 48, height: 40, radius: 10),
        SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [Skeleton(width: 160, height: 14), SizedBox(height: 8), Skeleton(height: 10)],
          ),
        ),
      ],
    ),
  );
}

/// Kategoriya xizmatlari yuklanmoqda: son qatori va xizmat kartalari skeletlari.
class _ServicesSkeleton extends StatelessWidget {
  const _ServicesSkeleton();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(padding: EdgeInsets.fromLTRB(4, 4, 0, 14), child: Skeleton(width: 90, height: 14)),
        for (var i = 0; i < 4; i++) ...[
          if (i > 0) const SizedBox(height: 12),
          const AppCard(
            child: Row(
              children: [
                Skeleton(width: 40, height: 32, radius: 8),
                SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [Skeleton(height: 14), SizedBox(height: 8), Skeleton(width: 140, height: 10)],
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    ),
  );
}

/// Yuklanayotgan ro'yxat: son qatori va karta skeletlari.
class _ListSkeleton extends StatelessWidget {
  const _ListSkeleton();

  @override
  Widget build(BuildContext context) => ListView(
    physics: const NeverScrollableScrollPhysics(),
    padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
    children: [
      const Padding(
        padding: EdgeInsets.fromLTRB(4, 12, 0, 16),
        child: Align(alignment: AlignmentDirectional.centerStart, child: Skeleton(width: 110, height: 14)),
      ),
      for (var i = 0; i < 4; i++) ...const [SellerCardSkeleton(), SizedBox(height: 12)],
    ],
  );
}
