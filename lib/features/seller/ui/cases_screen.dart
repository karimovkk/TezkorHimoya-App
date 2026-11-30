import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/router/open_route.dart';
import 'package:tezkor_himoya_app/core/router/routes.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/date_format.dart';
import 'package:tezkor_himoya_app/core/widgets/capsule_filter_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/empty_view.dart';
import 'package:tezkor_himoya_app/core/widgets/error_view.dart';
import 'package:tezkor_himoya_app/core/widgets/help_action.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/models/seller_case.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/case_rules.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/cases_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/cases_state.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/work_sections.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/case_compact_card.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/case_job_card.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/case_list_body.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/case_skeletons.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/work_filter_sheet.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/work_labels.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/work_search_field.dart';

/// Ro'yxat filtri: hammasi, faol, yopilgan (yakunlangan va arxivlangan).
enum CaseJobFilter { all, active, closed }

/// "Mening ishlarim" (`GET /lawyers/me/cases` va mijoz ismlari
/// `GET /lawyers/me/clients`, page_id: `lawyer_works`) — 2026-11-21 (advokat
/// v3 "A") alohida sahifa: bosh sahifa to'ri va yon menyudan ochiladi.
///
/// Mijozning tasdiqlangan ro'yxat naqshi: tepada qidiruv (mijoz, ish turi,
/// raqam, keyingi qadam) va "Filtrlar" — 7 holatdan biri (2026-11-23, web
/// `SellerCases`, desk `CasesApp`), ostida kapsula filtr (Hammasi · Faol ·
/// Yopilgan, sonlari — qidiruv va holat bilan), ish kartalari ([CaseJobCard]: ish
/// raqami, mijoz, ish turi, holat va bosqich, muddat va qolgan vaqt, keyingi
/// qadam); yopilganlari ixcham. Tartib ([CaseRules.sorted]): ochiq ishlar
/// muddat bo'yicha (o'tib ketgani birinchi), muddatsizlar, keyin yopilganlar.
///
/// Yashirin yoki tasdiqlanmagan hisobda so'rov yuborilmaydi (qulf).
///
/// Web: `components/portal/SellerCases.tsx`.
class CasesScreen extends ConsumerWidget {
  const CasesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final visible = casesVisible(ref.watch(sessionProvider));
    return Scaffold(
      appBar: AppBar(
        actions: const [HelpAction()],
        centerTitle: false,
        title: FittedBox(fit: BoxFit.scaleDown, child: Text(l.sellerWorkMyCases, maxLines: 1)),
      ),
      body: visible ? const _Cases() : EmptyView(icon: AppIcons.duoLock, message: l.sellerWorkNotAvailable),
    );
  }
}

class _Cases extends ConsumerStatefulWidget {
  const _Cases();

  @override
  ConsumerState<_Cases> createState() => _CasesState();
}

class _CasesState extends ConsumerState<_Cases> {
  CaseJobFilter _filter = CaseJobFilter.all;
  final _search = TextEditingController();
  String _query = '';

  /// "Holat" oynasidagi tanlov ('' — hammasi).
  String _status = '';

  static const _statusKey = 'status';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    try {
      await ref.read(casesProvider.notifier).refresh();
    } catch (e) {
      if (mounted) showErrorSnack(context, e);
    }
  }

  List<WorkFilterGroup> _groups(AppLocalizations l) => [
    WorkFilterGroup(
      key: _statusKey,
      title: l.aiWorkCaseStatus,
      options: [
        CapsuleFilter(value: '', label: l.aiWorkCaseStatusAll),
        for (final st in CaseRules.statuses) CapsuleFilter(value: st, label: WorkLabels.status(l, st)),
      ],
    ),
  ];

  Future<void> _filters(CasesState s) async {
    final l = AppLocalizations.of(context);
    final searched = s.cases.where((c) => CaseRules.matches(c, s.clientOf(c), _query)).toList();
    final picked = await showWorkFilterSheet(
      context,
      groups: _groups(l),
      selected: {_statusKey: _status},
      count: (_, value, _) => searched.where((c) => CaseRules.hasStatus(c, value)).length,
    );
    if (picked != null && mounted) setState(() => _status = picked[_statusKey] ?? '');
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final value = ref.watch(casesProvider);
    if (value.isLoading && !value.hasValue) return const CaseListSkeleton();
    if (value.hasError && !value.hasValue) {
      return ErrorView(error: value.error, onRetry: () => ref.invalidate(casesProvider));
    }
    final s = value.requireValue;
    if (s.cases.isEmpty) {
      return CaseEmptyRefresh(
        onRefresh: _refresh,
        icon: AppIcons.duoFolder,
        title: l.sellerWorkCasesEmptyTitle,
        message: l.sellerWorkCasesEmptyText,
      );
    }
    return _list(context, s);
  }

  Widget _list(BuildContext context, CasesState s) {
    final l = AppLocalizations.of(context);
    final narrowed = _query.trim().isNotEmpty || _status.isNotEmpty;
    final all = CaseRules.sorted(
      s.cases.where((c) => CaseRules.hasStatus(c, _status) && CaseRules.matches(c, s.clientOf(c), _query)).toList(),
    );
    final active = all.where((c) => !CaseRules.closed(c)).toList();
    final closed = all.where(CaseRules.closed).toList();
    final shown = switch (_filter) {
      CaseJobFilter.all => all,
      CaseJobFilter.active => active,
      CaseJobFilter.closed => closed,
    };
    return CaseListBody(
      listKey: ValueKey('$_filter|$_status'),
      onRefresh: _refresh,
      emptyIcon: narrowed ? AppIcons.duoSearch : AppIcons.duoFolder,
      emptyText: narrowed ? l.aiWorkEmptyFiltered : l.sellerWorkEmptyTab,
      filter: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          WorkSearchBar(
            controller: _search,
            hints: l.aiWorkSearchCases,
            onChanged: (v) => setState(() => _query = v),
            onFilters: () => _filters(s),
            filterCount: _status.isEmpty ? 0 : 1,
          ),
          const SizedBox(height: 10),
          CapsuleFilterBar<CaseJobFilter>(
            value: _filter,
            onChanged: (f) => setState(() => _filter = f),
            items: [
              CapsuleFilter(value: CaseJobFilter.all, label: l.commonAll, count: all.length),
              CapsuleFilter(value: CaseJobFilter.active, label: l.sellerWorkStageActive, count: active.length),
              CapsuleFilter(value: CaseJobFilter.closed, label: l.sellerWorkStageCompleted, count: closed.length),
            ],
          ),
        ],
      ),
      cards: [for (final c in shown) _card(context, s, c)],
    );
  }

  Widget _card(BuildContext context, CasesState s, SellerCase c) {
    final l = AppLocalizations.of(context);
    final open = c.id.isEmpty ? null : () => openRoute(context, Routes.caseDetail(c.id));
    if (CaseRules.closed(c)) {
      final archived = c.status.trim().toLowerCase() == 'archived';
      return CaseCompactCard(
        key: ValueKey(c.id),
        title: CaseJobCard.titleOf(l, c),
        state: WorkLabels.status(l, c.status),
        number: CaseJobCard.numberOf(c),
        date: formatDate(c.deadlineAt),
        image: archived ? 'assets/images/services/my_documents.png' : 'assets/images/statuses/done.png',
        onTap: open,
      );
    }
    return CaseJobCard(key: ValueKey(c.id), item: c, clientName: s.clientOf(c), onTap: open);
  }
}
