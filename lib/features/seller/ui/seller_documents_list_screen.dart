import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/router/open_route.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/lawyer_ai_access.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/utils/error_text.dart';
import 'package:tezkor_himoya_app/core/widgets/capsule_filter_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/empty_view.dart';
import 'package:tezkor_himoya_app/core/widgets/error_view.dart';
import 'package:tezkor_himoya_app/core/widgets/filter_switcher.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';
import 'package:tezkor_himoya_app/core/widgets/help_action.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/models/lawyer_doc_request.dart';
import 'package:tezkor_himoya_app/features/seller/data/work/models/doc_pool_item.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/doc_pool_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/doc_rules.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/my_doc_requests_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/work_sections.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/case_ai_tools.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/case_compact_card.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/case_kit.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/case_list_body.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/case_skeletons.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/doc_job_card.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/doc_job_view.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/doc_pool_card.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/work_error_codes.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/work_filter_sheet.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/work_labels.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/work_empty_card.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/work_search_field.dart';

/// Ro'yxat filtri: hammasi (kirishda), yangi (navbat), faol (o'z yozuvlari),
/// yakunlangan.
enum DocJobFilter { all, fresh, active, done }

/// "Hujjat so'rovlari" (2026-11-21, advokat v3 "A") — alohida sahifa: bosh
/// sahifa to'ri va yon menyudan ochiladi (`Routes.sellerDocumentsList`; eski
/// `?section=documents` havolalari ham shu yerga). Buyurtmalar tabining
/// ichida emas.
///
/// Tepada qidiruv (mijoz, hujjat, xizmat) va "Filtrlar" (ish turi, hujjat
/// turi, davr, saralash — 2026-11-23, web `DocumentRequestsInbox`); navbatda
/// 24 soatdan ko'p kutgan so'rovda "24 soatdan beri kutmoqda". Sarlavhada
/// "TH AI" (`lawyer_document_request`).
///
/// Mijozning tasdiqlangan ro'yxat naqshi: tepada bitta qator kapsula filtr —
/// «Hammasi» (kirishda; 2026-11-24, egasi: "avtomatik filtr yonishi kerak
/// emas" — guruhlar: Yangi, Faol, Yakunlangan, sarlavhasi va soni bilan),
/// "Yangi" (navbatdagi so'rovlar, soni bilan; birinchi olgan advokat
/// bajaradi — "Ishni olish"), "Faol" (o'z yozuvlari — ish kartasi, 4 qadam,
/// holat qatori va chat), "Yakunlangan" (ixcham). Faqat tanlangan filtr
/// yuklanadi («Hammasi» — uchalasi; navbat soni uchun navbat doim). Filtr
/// almashganda ro'yxat silliq almashadi ([FilterSwitcher]). Ikki qavat tab yo'q.
///
/// Navbat: `GET /call-center/document-requests/open` (403 — bu hisob uchun
/// yopiq: server izohi, xato emas). O'z yozuvlari: `GET /lawyers/me/
/// document-requests` ("Faol" — yakunlanmaganlari, navbatdagilarsiz) va
/// `?status=completed`. Rol siyosati yopgan (`lawyer_document_requests`) yoki
/// tasdiqlanmagan hisobda so'rov yuborilmaydi. Hodisalarda o'zi yangilanadi.
///
/// Web: `components/portal/DocumentRequestsInbox.tsx`.
class SellerDocumentsListScreen extends ConsumerWidget {
  const SellerDocumentsListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final visible = visibleWorkSections(ref.watch(sessionProvider)).contains(WorkSection.documents);
    return Scaffold(
      appBar: AppBar(
        centerTitle: false,
        title: FittedBox(fit: BoxFit.scaleDown, child: Text(l.sellerKitMenuDocuments, maxLines: 1)),
        actions: [
          if (visible)
            WorkAiButton(
              route: lawyerAiAboutRoute(
                pageId: 'lawyer_document_request',
                context: {'label': l.sellerKitMenuDocuments},
              ),
            ),
          const HelpAction(),
        ],
      ),
      body: visible ? const _DocJobs() : EmptyView(icon: AppIcons.duoLock, message: l.sellerWorkNotAvailable),
    );
  }
}

class _DocJobs extends ConsumerStatefulWidget {
  const _DocJobs();

  @override
  ConsumerState<_DocJobs> createState() => _DocJobsState();
}

class _DocJobsState extends ConsumerState<_DocJobs> {
  DocJobFilter _filter = DocJobFilter.all;
  final _search = TextEditingController();
  String _query = '';
  Map<String, String> _picked = const {};

  static const _flow = 'flow';
  static const _docType = 'doc_type';
  static const _period = 'period';
  static const _sort = 'sort';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  /// Hujjat turlari — yuklangan navbat va o'z yozuvlaridan (web `docTypes`).
  List<String> _docTypes() {
    final pool = ref.read(docPoolProvider).value?.items ?? const [];
    final mine = ref.read(myDocRequestsProvider(DocTab.assigned)).value ?? const [];
    final all = {
      for (final p in pool)
        if (p.requestedDocumentType.trim().isNotEmpty) p.requestedDocumentType.trim(),
      for (final r in mine)
        if (r.requestedDocumentType.trim().isNotEmpty) r.requestedDocumentType.trim(),
    }.toList()..sort();
    return all;
  }

  List<WorkFilterGroup> _groups(AppLocalizations l) => [
    WorkFilterGroup(
      key: _flow,
      title: l.aiWorkFlow,
      options: [
        CapsuleFilter(value: '', label: l.aiWorkFlowAll),
        for (final f in DocRules.flows) CapsuleFilter(value: f, label: WorkLabels.flow(l, f)),
      ],
    ),
    if (_docTypes() case final types when types.isNotEmpty)
      WorkFilterGroup(
        key: _docType,
        title: l.aiWorkDocType,
        options: [
          CapsuleFilter(value: '', label: l.aiWorkDocTypeAll),
          for (final t in types) CapsuleFilter(value: t, label: serverText(context, t)),
        ],
      ),
    WorkFilterGroup(
      key: _period,
      title: l.aiWorkPeriod,
      options: [
        CapsuleFilter(value: WorkPeriod.all.wire, label: l.aiWorkPeriodAll),
        CapsuleFilter(value: WorkPeriod.today.wire, label: l.aiWorkPeriodToday),
        CapsuleFilter(value: WorkPeriod.week.wire, label: l.aiWorkPeriodWeek),
        CapsuleFilter(value: WorkPeriod.month.wire, label: l.aiWorkPeriodMonth),
      ],
    ),
    WorkFilterGroup(
      key: _sort,
      title: l.aiWorkSort,
      initial: WorkSort.newest.wire,
      options: [
        CapsuleFilter(value: WorkSort.newest.wire, label: l.aiWorkSortNew),
        CapsuleFilter(value: WorkSort.oldest.wire, label: l.aiWorkSortOld),
      ],
    ),
  ];

  Future<void> _filters() async {
    final l = AppLocalizations.of(context);
    final picked = await showWorkFilterSheet(context, groups: _groups(l), selected: _picked);
    if (picked != null && mounted) setState(() => _picked = picked);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    // Navbat soni — "Yangi" kapsulasida (navbat doim yuklanadi, avvalgidek).
    final pool = ref.watch(docPoolProvider.select((v) => v.value?.visible.length));
    final filter = DocListFilter(
      flow: _picked[_flow] ?? '',
      docType: _picked[_docType] ?? '',
      period: WorkPeriod.of(_picked[_period] ?? ''),
      sort: WorkSort.of(_picked[_sort] ?? '', fallback: WorkSort.newest),
      query: _query,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 2, 16, 10),
          child: WorkSearchBar(
            controller: _search,
            hints: l.aiWorkSearchDocs,
            onChanged: (v) => setState(() => _query = v),
            onFilters: _filters,
            filterCount: workFilterCount(_groups(l), _picked),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: CapsuleFilterBar<DocJobFilter>(
            value: _filter,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            semanticLabel: l.sellerKitMenuDocuments,
            onChanged: (f) => setState(() => _filter = f),
            items: [
              CapsuleFilter(value: DocJobFilter.all, label: l.commonAll),
              CapsuleFilter(value: DocJobFilter.fresh, label: l.sellerWorkStageNew, count: pool),
              CapsuleFilter(value: DocJobFilter.active, label: l.sellerWorkStageActive),
              CapsuleFilter(value: DocJobFilter.done, label: l.sellerWorkStageCompleted),
            ],
          ),
        ),
        Expanded(
          child: FilterSwitcher(
            filterKey: _filter,
            child: switch (_filter) {
              DocJobFilter.all => _AllDocs(filter: filter),
              DocJobFilter.fresh => _PoolList(filter: filter),
              DocJobFilter.active => _MineList(tab: DocTab.assigned, activeOnly: true, filter: filter),
              DocJobFilter.done => _MineList(tab: DocTab.done, filter: filter),
            },
          ),
        ),
      ],
    );
  }
}

/// Ro'yxat ustidagi qidiruv va filtrlar (yuklangan ro'yxat ustida, web kabi).
class DocListFilter {
  const DocListFilter({
    this.flow = '',
    this.docType = '',
    this.period = WorkPeriod.all,
    this.sort = WorkSort.newest,
    this.query = '',
  });

  final String flow;
  final String docType;
  final WorkPeriod period;
  final WorkSort sort;
  final String query;

  /// Qidiruv yoki filtr qo'llanganmi (bo'sh natija matni uchun).
  bool get narrowed => query.trim().isNotEmpty || flow.isNotEmpty || docType.isNotEmpty || period != WorkPeriod.all;

  bool passes(DocFilterRow r) => DocRules.passes(r, flow: flow, docType: docType, period: period, query: query);

  List<T> apply<T>(List<T> rows, DocFilterRow Function(T) row) => workSorted(
    [
      for (final r in rows)
        if (passes(row(r))) r,
    ],
    sort,
    (r) => row(r).createdAt,
  );
}

/// Navbatdagi so'rovlar — "Ishni olish" kartalari.
class _PoolList extends ConsumerWidget {
  const _PoolList({required this.filter});

  final DocListFilter filter;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final value = ref.watch(docPoolProvider);
    Future<void> refresh() async {
      try {
        await ref.read(docPoolProvider.notifier).refresh();
      } catch (e) {
        if (context.mounted) showErrorSnack(context, e);
      }
    }

    // 403 — navbat bu hisob uchun yopiq: qayta urinish emas, server izohi.
    final err = value.error;
    if (!value.hasValue && err is ApiError && err.isForbidden) {
      final text = errorText(context, err, codes: workErrorCodes(l));
      return CaseEmptyRefresh(
        onRefresh: refresh,
        icon: AppIcons.duoLock,
        message: text.isNotEmpty ? text : l.sellerWorkNotAvailable,
      );
    }
    if (value.isLoading && !value.hasValue) return const CaseCardsSkeleton();
    if (value.hasError && !value.hasValue) {
      return ErrorView(error: value.error, onRetry: () => ref.invalidate(docPoolProvider));
    }
    final all = value.value?.visible ?? const [];
    if (all.isEmpty) {
      return CaseEmptyRefresh(onRefresh: refresh, icon: AppIcons.duoDocument, message: l.sellerWorkDocPoolEmpty);
    }
    final items = filter.apply(all, DocFilterRow.pool);
    return CaseCardsList(
      onRefresh: refresh,
      emptyIcon: AppIcons.duoSearch,
      emptyText: l.aiWorkEmptyFiltered,
      cards: [for (final p in items) DocPoolCard(key: ValueKey(p.id), item: p)],
    );
  }
}

/// Advokatning o'z yozuvlari ([tab]): faol — ish kartasi, yakunlangan —
/// ixcham karta. Muharrir yopiq yozuv bosilmaydi (kartada sababi).
class _MineList extends ConsumerWidget {
  const _MineList({required this.tab, required this.filter, this.activeOnly = false});

  final DocTab tab;
  final DocListFilter filter;

  /// Faqat yakunlanmaganlari ("Faol").
  final bool activeOnly;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final provider = myDocRequestsProvider(tab);
    final value = ref.watch(provider);
    Future<void> refresh() async {
      try {
        await ref.read(provider.notifier).refresh();
      } catch (e) {
        if (context.mounted) showErrorSnack(context, e);
      }
    }

    if (value.isLoading && !value.hasValue) return const CaseCardsSkeleton();
    if (value.hasError && !value.hasValue) {
      return ErrorView(error: value.error, onRetry: () => ref.invalidate(provider));
    }
    final rows = value.value ?? const <LawyerDocRequest>[];
    final all = activeOnly ? rows.where((r) => !DocJobView.closed(r)).toList() : rows;
    if (all.isEmpty) {
      return CaseEmptyRefresh(
        onRefresh: refresh,
        icon: AppIcons.duoFolder,
        title: l.sellerWorkDocEmpty,
        message: l.sellerWorkDocEmptyText,
      );
    }
    final items = filter.apply(all, DocFilterRow.mine);
    return CaseCardsList(
      onRefresh: refresh,
      emptyIcon: filter.narrowed ? AppIcons.duoSearch : AppIcons.duoFolder,
      emptyText: filter.narrowed ? l.aiWorkEmptyFiltered : l.sellerWorkEmptyTab,
      cards: [for (final r in items) _docCard(context, r, chats: workChatsOpen(ref))],
    );
  }
}

/// «Hammasi»: navbat ("Yangi"), o'z yozuvlarining faollari va yakunlanganlari
/// bitta ro'yxatda — har guruh sarlavhasi va soni bilan, bo'sh guruh
/// chizilmaydi. Navbat bu hisob uchun yopiq (403) bo'lsa — faqat o'z
/// yozuvlari. Hammasi xato bersa — "Qayta urinish"; hech narsa yo'q — izoh;
/// qidiruv yoki filtrga mos yo'q — glifli karta.
class _AllDocs extends ConsumerWidget {
  const _AllDocs({required this.filter});

  final DocListFilter filter;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final pool = ref.watch(docPoolProvider);
    final mine = ref.watch(myDocRequestsProvider(DocTab.assigned));
    final closed = ref.watch(myDocRequestsProvider(DocTab.done));
    Future<void> refresh() async {
      try {
        await Future.wait([
          ref.read(docPoolProvider.notifier).refresh(),
          ref.read(myDocRequestsProvider(DocTab.assigned).notifier).refresh(),
          ref.read(myDocRequestsProvider(DocTab.done).notifier).refresh(),
        ]);
      } catch (e) {
        if (context.mounted) showErrorSnack(context, e);
      }
    }

    final sources = [pool, mine, closed];
    if (sources.every((v) => v.isLoading && !v.hasValue)) return const CaseCardsSkeleton();
    // Navbat yopiq (403) — xato emas: faqat o'z yozuvlari.
    bool failed(AsyncValue<Object?> v) =>
        !v.hasValue && v.hasError && !(v.error is ApiError && (v.error! as ApiError).isForbidden);
    if (sources.every((v) => !v.hasValue && v.hasError) && sources.any(failed)) {
      return ErrorView(
        error: sources.firstWhere(failed).error,
        onRetry: () {
          ref.invalidate(docPoolProvider);
          ref.invalidate(myDocRequestsProvider(DocTab.assigned));
          ref.invalidate(myDocRequestsProvider(DocTab.done));
        },
      );
    }
    final fresh = filter.apply<DocPoolItem>(pool.value?.visible ?? const [], DocFilterRow.pool);
    final active = filter.apply([
      for (final r in mine.value ?? const <LawyerDocRequest>[])
        if (!DocJobView.closed(r)) r,
    ], DocFilterRow.mine);
    // "Yakunlangan" ro'yxati — o'z sahifasidagidek; faol ro'yxatdagi yopilganlar ham (takrorsiz).
    final seen = <String>{};
    final done = filter.apply([
      for (final r in [
        ...?closed.value,
        for (final r in mine.value ?? const <LawyerDocRequest>[])
          if (DocJobView.closed(r)) r,
      ])
        if (seen.add(r.id)) r,
    ], DocFilterRow.mine);
    final loading = sources.any((v) => v.isLoading && !v.hasValue);
    if (fresh.isEmpty && active.isEmpty && done.isEmpty && !loading) {
      if (filter.narrowed) {
        return CaseCardsList(
          onRefresh: refresh,
          emptyIcon: AppIcons.duoSearch,
          emptyText: l.aiWorkEmptyFiltered,
          cards: const [],
        );
      }
      return CaseEmptyRefresh(
        onRefresh: refresh,
        icon: AppIcons.duoFolder,
        title: l.sellerWorkDocEmpty,
        message: l.sellerWorkDocEmptyText,
      );
    }
    final chats = workChatsOpen(ref);
    Widget head(String title, int count, String image) => Padding(
      padding: const EdgeInsets.only(top: 2, left: 2, right: 2),
      child: WorkGroupHead(title: title, count: count, image: image),
    );
    return CaseCardsList(
      onRefresh: refresh,
      emptyIcon: AppIcons.duoFolder,
      emptyText: l.sellerWorkEmptyTab,
      cards: [
        if (fresh.isNotEmpty) ...[
          head(l.sellerWorkStageNew, fresh.length, 'assets/images/glyphs/inbox.png'),
          for (final p in fresh) DocPoolCard(key: ValueKey('pool-${p.id}'), item: p),
        ],
        if (active.isNotEmpty) ...[
          head(l.sellerWorkStageActive, active.length, 'assets/images/statuses/work.png'),
          for (final r in active) _docCard(context, r, chats: chats),
        ],
        if (done.isNotEmpty) ...[
          head(l.sellerWorkStageCompleted, done.length, 'assets/images/statuses/done.png'),
          for (final r in done) _docCard(context, r, chats: chats),
        ],
        if (loading)
          const Center(
            child: SizedBox.square(
              dimension: 24,
              child: CircularProgressIndicator(strokeWidth: 2.4, strokeCap: StrokeCap.round),
            ),
          ),
      ],
    );
  }
}

/// O'z yozuvi kartasi: yopilgani — ixcham, faoli — ish kartasi, holat qatori
/// va bitta amal (chat — xabarlar hisobga ochiq bo'lsa, aks holda topshirish
/// sahifasi). Muharrir yopiq yozuv bosilmaydi (kartada sababi).
Widget _docCard(BuildContext context, LawyerDocRequest r, {required bool chats}) {
  final l = AppLocalizations.of(context);
  final open = DocRules.opens(r) && r.id.isNotEmpty ? () => openRoute(context, Routes.sellerDocument(r.id)) : null;
  if (DocJobView.closed(r)) {
    return CaseCompactCard(
      key: ValueKey(r.id),
      title: DocJobView.title(context, r),
      state: l.sellerWorkDocBadgeSent,
      number: r.requestWorkId,
      date: r.createdAt == null ? '' : l.sellerWorkV3RequestedAt(formatDate(r.createdAt)),
      image: DocJobView.glyphSend,
      onTap: open,
    );
  }
  final room = r.secureChatRoomId;
  return DocJobCard(
    key: ValueKey(r.id),
    request: r,
    onTap: open,
    footer: [
      docJobStateBar(context, r),
      // Bitta amal: chat (xabarlar hisobga ochiq bo'lsa), aks holda — topshirish sahifasi.
      if (room.isNotEmpty && open != null && chats)
        WideButton(
          label: l.sellerWorkOpenChat,
          icon: AppIcons.chat,
          height: 46,
          onPressed: () => openWorkChat(context, room),
        )
      else if (open != null)
        WideButton(label: l.sellerWorkV3DocSteps, icon: AppIcons.send, height: 46, onPressed: open),
    ],
  );
}
