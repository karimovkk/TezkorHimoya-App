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
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';
import 'package:tezkor_himoya_app/core/widgets/help_action.dart';

import 'package:tezkor_himoya_app/features/seller/data/work/models/assigned_urgent.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/assigned_urgent_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/assigned_urgent_state.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/urgent_rules.dart';
import 'package:tezkor_himoya_app/features/seller/logic/work/work_sections.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/case_compact_card.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/case_kit.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/case_list_body.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/case_skeletons.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/urgent_job_card.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/urgent_job_view.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/urgent_join.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/work_filter_sheet.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/work_labels.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/work/work_search_field.dart';

/// Ro'yxat filtri: hammasi, faol, yakunlangan (bekor qilingan va muddati
/// o'tganlar bilan).
enum UrgentJobFilter { all, active, closed }

/// "Tezkor so'rovlar" (2026-11-21, advokat v3 "A") — alohida sahifa: bosh
/// sahifa to'ri va yon menyudan ochiladi (`Routes.sellerUrgentList`; eski
/// `?section=urgent` havolalari ham shu yerga). Buyurtmalar tabining ichida
/// emas.
///
/// Mijozning tasdiqlangan "Mening so'rovlarim" naqshi: tepada qidiruv
/// (mijoz, ISH, ehtiyoj, xizmat) va "Filtrlar" (kim olgan, xizmat turi, davr,
/// saralash — 2026-11-23, web `UrgentAssignedPanel`), ostida kapsula filtr
/// (Hammasi · Faol · Yakunlangan, sonlari bilan), ish kartalari — faol
/// so'rov to'liq karta ([UrgentJobCard]: advokat yo'li, holat qatori va
/// bitta amal — "Uchrashuvga kirish" yoki "Chatni ochish"), yopilganlari
/// ixcham. Tartib — diqqat bo'yicha ([UrgentRules.sorted]): jonli uchrashuv,
/// vaqti belgilangan, ishdagi, keyin yopilganlar.
///
/// `GET /urgent-advokat/requests/assigned`; 401/403/404/405/501 — "mavjud
/// emas" (xato emas). Rol siyosati yopgan (`urgent_jobs`) yoki tasdiqlanmagan
/// hisobda so'rov yuborilmaydi (router ham ochmaydi). Hodisalarda o'zi
/// yangilanadi; pastga tortib yangilash.
///
/// Web: `components/portal/UrgentAssignedPanel.tsx`.
class SellerUrgentListScreen extends ConsumerWidget {
  const SellerUrgentListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final visible = visibleWorkSections(ref.watch(sessionProvider)).contains(WorkSection.urgent);
    return Scaffold(
      appBar: AppBar(
        actions: const [HelpAction()],
        centerTitle: false,
        title: FittedBox(fit: BoxFit.scaleDown, child: Text(l.sellerKitMenuUrgent, maxLines: 1)),
      ),
      body: visible ? const _UrgentJobs() : EmptyView(icon: AppIcons.duoLock, message: l.sellerWorkUrgentUnavailable),
    );
  }
}

class _UrgentJobs extends ConsumerStatefulWidget {
  const _UrgentJobs();

  @override
  ConsumerState<_UrgentJobs> createState() => _UrgentJobsState();
}

class _UrgentJobsState extends ConsumerState<_UrgentJobs> {
  UrgentJobFilter _filter = UrgentJobFilter.all;
  final _search = TextEditingController();
  String _query = '';

  /// Filtrlar oynasidagi tanlovlar (kalit → qiymat; '' — hammasi).
  Map<String, String> _picked = const {};

  static const _owner = 'owner';
  static const _kind = 'kind';
  static const _period = 'period';
  static const _sort = 'sort';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    try {
      await ref.read(assignedUrgentProvider.notifier).refresh();
    } catch (e) {
      if (mounted) showErrorSnack(context, e);
    }
  }

  List<WorkFilterGroup> _groups(AppLocalizations l) => [
    WorkFilterGroup(
      key: _owner,
      title: l.aiWorkOwner,
      options: [
        CapsuleFilter(value: '', label: l.aiWorkOwnerAll),
        CapsuleFilter(value: 'free', label: l.aiWorkOwnerFree),
        CapsuleFilter(value: 'mine', label: l.aiWorkOwnerMine),
        CapsuleFilter(value: 'others', label: l.aiWorkOwnerOthers),
      ],
    ),
    WorkFilterGroup(
      key: _kind,
      title: l.aiWorkKind,
      options: [
        CapsuleFilter(value: '', label: l.aiWorkKindAll),
        for (final k in UrgentRules.kinds) CapsuleFilter(value: k, label: WorkLabels.urgentKind(l, k)),
      ],
    ),
    _periodGroup(l),
    WorkFilterGroup(
      key: _sort,
      title: l.aiWorkSort,
      initial: WorkSort.attention.wire,
      options: [
        CapsuleFilter(value: WorkSort.attention.wire, label: l.aiWorkSortAttention),
        CapsuleFilter(value: WorkSort.newest.wire, label: l.aiWorkSortNew),
        CapsuleFilter(value: WorkSort.oldest.wire, label: l.aiWorkSortOld),
      ],
    ),
  ];

  WorkFilterGroup _periodGroup(AppLocalizations l) => WorkFilterGroup(
    key: _period,
    title: l.aiWorkPeriod,
    options: [
      CapsuleFilter(value: WorkPeriod.all.wire, label: l.aiWorkPeriodAll),
      CapsuleFilter(value: WorkPeriod.today.wire, label: l.aiWorkPeriodToday),
      CapsuleFilter(value: WorkPeriod.week.wire, label: l.aiWorkPeriodWeek),
      CapsuleFilter(value: WorkPeriod.month.wire, label: l.aiWorkPeriodMonth),
    ],
  );

  /// Qidiruv va oynadagi filtrlar ([skip] — shu guruh hisobga olinmaydi: son uchun).
  List<AssignedUrgent> _narrow(List<AssignedUrgent> items, Map<String, String> f, {String skip = ''}) {
    final l = AppLocalizations.of(context);
    final me = ref.read(sessionProvider).user?.id ?? '';
    final kind = f[_kind] ?? '';
    final owner = f[_owner] ?? '';
    final period = WorkPeriod.of(f[_period] ?? '');
    return [
      for (final r in items)
        if ((skip == _kind || kind.isEmpty || r.serviceKind == kind) &&
            (skip == _owner || owner.isEmpty || UrgentRules.owner(r, me) == owner) &&
            (skip == _period || workInPeriod(r.createdAt, period)) &&
            UrgentRules.matches(r, UrgentJobView.kind(l, r), _query))
          r,
    ];
  }

  Future<void> _filters(List<AssignedUrgent> items) async {
    final l = AppLocalizations.of(context);
    final picked = await showWorkFilterSheet(
      context,
      groups: _groups(l),
      selected: _picked,
      count: (group, value, selection) {
        if (group == _sort) return null;
        return _narrow(items, {...selection, group: value}).length;
      },
    );
    if (picked != null && mounted) setState(() => _picked = picked);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final value = ref.watch(assignedUrgentProvider);
    if (value.isLoading && !value.hasValue) return const CaseListSkeleton();
    if (value.hasError && !value.hasValue) {
      return ErrorView(error: value.error, onRetry: () => ref.invalidate(assignedUrgentProvider));
    }
    final s = value.requireValue;
    if (s.missing) {
      return CaseEmptyRefresh(onRefresh: _refresh, icon: AppIcons.duoLock, message: l.sellerWorkUrgentUnavailable);
    }
    if (s.items.isEmpty) {
      return CaseEmptyRefresh(
        onRefresh: _refresh,
        icon: AppIcons.duoBolt,
        title: l.sellerWorkUrgentEmptyTitle,
        message: l.sellerWorkUrgentEmptyText,
      );
    }
    return _list(context, s);
  }

  Widget _list(BuildContext context, AssignedUrgentState s) {
    final l = AppLocalizations.of(context);
    final groups = _groups(l);
    final count = workFilterCount(groups, _picked);
    final narrowed = _query.trim().isNotEmpty || count > 0;
    final sort = WorkSort.of(_picked[_sort] ?? '');
    final all = workSorted(_narrow(s.items, _picked), sort, (r) => r.createdAt);
    final active = all.where((r) => !UrgentJobView.closed(r)).toList();
    final closed = all.where(UrgentJobView.closed).toList();
    final shown = switch (_filter) {
      UrgentJobFilter.all => all,
      UrgentJobFilter.active => active,
      UrgentJobFilter.closed => closed,
    };
    return CaseListBody(
      listKey: ValueKey('$_filter|${_picked.values.join('|')}'),
      onRefresh: _refresh,
      emptyIcon: narrowed ? AppIcons.duoSearch : AppIcons.duoBolt,
      emptyText: narrowed ? l.aiWorkEmptyFiltered : l.sellerWorkEmptyTab,
      filter: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          WorkSearchBar(
            controller: _search,
            hints: l.aiWorkSearchUrgent,
            onChanged: (v) => setState(() => _query = v),
            onFilters: () => _filters(s.items),
            filterCount: count,
          ),
          const SizedBox(height: 10),
          CapsuleFilterBar<UrgentJobFilter>(
            value: _filter,
            onChanged: (f) => setState(() => _filter = f),
            items: [
              CapsuleFilter(value: UrgentJobFilter.all, label: l.commonAll, count: all.length),
              CapsuleFilter(value: UrgentJobFilter.active, label: l.sellerWorkStageActive, count: active.length),
              CapsuleFilter(value: UrgentJobFilter.closed, label: l.sellerWorkStageCompleted, count: closed.length),
            ],
          ),
        ],
      ),
      cards: [for (final r in shown) _card(context, r)],
    );
  }

  Widget _card(BuildContext context, AssignedUrgent r) {
    final l = AppLocalizations.of(context);
    final open = r.id.isEmpty ? null : () => openRoute(context, Routes.sellerUrgent(r.id));
    if (UrgentJobView.closed(r)) {
      return CaseCompactCard(
        key: ValueKey(r.id),
        title: UrgentJobView.kind(l, r),
        state: UrgentJobView.closedState(l, r),
        number: r.workId,
        date: formatDate(UrgentJobView.closedAt(r)),
        image: r.status == 'expired' ? UrgentJobView.glyphExpired : UrgentJobView.glyphDone,
        closed: r.status == 'cancelled',
        onTap: open,
      );
    }
    final room = r.secureChatRoomId;
    final peers = UrgentJobView.peersOf(r, ref.read(sessionProvider).user?.id ?? '');
    return UrgentJobCard(
      key: ValueKey(r.id),
      request: r,
      onTap: open,
      footer: [
        UrgentJobStateBar(request: r),
        // Web: yaqinlashayotgan uchrashuvda guruhdagi boshqa advokatlar.
        if (UrgentRules.upcoming(r) && peers.isNotEmpty)
          CaseNote(icon: AppIcons.people, text: l.sellerWorkUrgentPanelOthers(peers.join(', '))),
        // Bitta amal: uchrashuvga kirish (qo'ng'iroq ochilgan bo'lsa), aks holda chat
        // (xabarlar hisobga ochiq bo'lsa).
        if (UrgentRules.joinable(r))
          UrgentJoinButton(request: r, compact: true)
        else if (room.isNotEmpty && workChatsOpen(ref))
          WideButton(
            label: l.sellerWorkOpenChat,
            icon: AppIcons.chat,
            height: 46,
            onPressed: () => openWorkChat(context, room),
          ),
      ],
    );
  }
}
