import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/capsule_filter_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/empty_view.dart';
import 'package:tezkor_himoya_app/core/widgets/error_view.dart';
import 'package:tezkor_himoya_app/core/widgets/filter_switcher.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/inline_action.dart';
import 'package:tezkor_himoya_app/core/widgets/section_header.dart';
import 'package:tezkor_himoya_app/core/widgets/skeleton.dart';
import 'package:tezkor_himoya_app/core/widgets/state_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/tinted_glyph.dart';
import 'package:tezkor_himoya_app/core/widgets/help_action.dart';
import 'package:tezkor_himoya_app/features/seller/data/org/models/org_member.dart';
import 'package:tezkor_himoya_app/features/seller/data/org/models/org_work_item.dart';
import 'package:tezkor_himoya_app/features/seller/data/org/models/owner_dashboard.dart';
import 'package:tezkor_himoya_app/features/seller/logic/org/organization_controller.dart';
import 'package:tezkor_himoya_app/features/seller/ui/org/org_add_member_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/org/org_member_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/org/org_workload_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/org/widgets/org_labels.dart';
import 'package:tezkor_himoya_app/features/seller/ui/org/widgets/org_member_tile.dart';
import 'package:tezkor_himoya_app/features/seller/ui/org/widgets/org_work_row.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/page_title.dart';

/// Faol ishlar filtri (null — «Hammasi», kirishda).
enum _WorkTab { orders, cases, urgent }

/// Tashkilot sahifasi (web `OwnerDashboard`; egasi bo'lmasa — `OrganizationsPanel`
/// a'zolar oynasi): `GET /organizations/{id}/owner/dashboard`, 403 —
/// `GET …/members`.
///
/// Egasiga (plitkasiz, mijoz uslubida):
/// - tepada tashkilot nomi va yig'indi bitta oddiy qatorda: "12 a'zo · 9 tasi
///   tasdiqlangan · 4 faol buyurtma · 3 ish · 1 Tezkor";
/// - "Ish yuklamasi" (a'zo va holat bo'yicha filtr, sahifalar);
/// - "A'zolar · N" — har biri karta (lavozim, turi, hudud, tasdiq, reyting,
///   ish yuki), bosilsa — a'zo sahifasi (xizmatlari va ish yuki);
///   "A'zo qo'shish" (qidiruv `GET /lawyers` → `POST …/members`);
/// - "Faol ishlar" — bitta qator kapsula filtr («Hammasi» · Buyurtmalar ·
///   Ishlar · Tezkor; kirishda «Hammasi» — 2026-11-24, egasi: "avtomatik filtr
///   yonishi kerak emas": guruhlar sarlavhasi va soni bilan) va ish qatorlari,
///   bosilsa — tafsilotlar oynasi. Filtr almashganda ro'yxat
///   silliq almashadi; bo'sh holat — glifli karta (yolg'iz matn emas).
///
/// Ega emas — izoh va faqat a'zolar ro'yxati. Yo'l backendda yo'q — "tez
/// orada"; rol siyosati yopgan (403 `role_page_access_denied`) — yopiq.
class OrganizationScreen extends ConsumerStatefulWidget {
  const OrganizationScreen({super.key, required this.orgId});

  final String orgId;

  @override
  ConsumerState<OrganizationScreen> createState() => _OrganizationScreenState();
}

class _OrganizationScreenState extends ConsumerState<OrganizationScreen> {
  _WorkTab? _tab;

  /// A'zo qo'shish 403 bilan rad etildi — tugma yashiriladi (web `addDenied`).
  bool _addDenied = false;

  Future<void> _addMember() async {
    final l = AppLocalizations.of(context);
    final result = await Navigator.of(context)
        .push<OrgAddMemberResult>(MaterialPageRoute(builder: (_) => OrgAddMemberScreen(orgId: widget.orgId)));
    if (!mounted || result == null) return;
    if (result == OrgAddMemberResult.denied) {
      setState(() => _addDenied = true);
      showSnack(context, l.organizationAddDenied);
    } else {
      showSnack(context, l.organizationAddDone);
    }
  }

  void _openMember(OrgMemberRow m) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => OrgMemberScreen(orgId: widget.orgId, memberId: m.userId),
    ),
  );

  void _openWorkload() =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => OrgWorkloadScreen(orgId: widget.orgId)));

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final async = ref.watch(organizationProvider(widget.orgId));
    final view = async.value;
    final title = view is OwnerOrgView && view.dashboard.orgName.isNotEmpty
        ? serverText(context, view.dashboard.orgName)
        : l.organizationTitle;
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Scaffold(
      appBar: AppBar(actions: const [HelpAction()], title: PageTitle(title)),
      body: async.when(
        skipLoadingOnRefresh: true,
        skipLoadingOnReload: true,
        skipError: true,
        loading: () => const _DashboardSkeleton(),
        error: (e, _) {
          if (e is ApiError && e.isRouteMissing) {
            return EmptyView(icon: AppIcons.duoBuildings, message: l.commonComingSoon);
          }
          if (e is ApiError && e.isRoleDenied) return EmptyView(icon: AppIcons.duoLock, message: l.commonPageClosed);
          return Padding(
            padding: EdgeInsets.only(bottom: bottom),
            child: ErrorView(error: e, onRetry: () => ref.invalidate(organizationProvider(widget.orgId))),
          );
        },
        data: (v) => RefreshIndicator.adaptive(
          onRefresh: () => ref.read(organizationProvider(widget.orgId).notifier).refresh(),
          child: switch (v) {
            OwnerOrgView(:final dashboard) => _owner(context, dashboard),
            MembersOrgView(:final members) => _members(context, members),
          },
        ),
      ),
    );
  }

  Widget _addButton(AppLocalizations l) => _addDenied
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.only(top: 12),
          child: InlineAction(
            label: l.organizationAddMember,
            icon: AppIcons.personAdd,
            expand: true,
            onPressed: _addMember,
          ),
        );

  Widget _owner(BuildContext context, OwnerDashboard d) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final muted = theme.textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant, height: 1.35);
    final summary = joinFacts([
      l.organizationSumMembers(d.members),
      l.organizationSumVerified(d.verifiedMembers),
      l.organizationSumOrders(d.activeOrders),
      l.organizationSumCases(d.activeCases),
      l.organizationSumUrgent(d.urgentRequests),
    ]);
    List<OrgWorkItem> works(_WorkTab t) => switch (t) {
      _WorkTab.orders => d.orders,
      _WorkTab.cases => d.cases,
      _WorkTab.urgent => d.urgent,
    };
    String label(_WorkTab t) => switch (t) {
      _WorkTab.orders => l.organizationTabOrders,
      _WorkTab.cases => l.organizationTabCases,
      _WorkTab.urgent => l.organizationTabUrgent,
    };
    final tab = _tab;
    final total = d.orders.length + d.cases.length + d.urgent.length;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(16, 4, 16, 28 + MediaQuery.paddingOf(context).bottom),
      children: [
        AppCard(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(summary, style: muted),
              const SizedBox(height: 12),
              InlineAction(
                label: l.organizationWorkload,
                icon: AppIcons.chartBar,
                expand: true,
                onPressed: _openWorkload,
              ),
            ],
          ),
        ),
        SectionHeader(
          title: '${l.organizationMembers} · ${d.memberRows.length}',
          padding: const EdgeInsets.only(top: 22, bottom: 6),
        ),
        if (d.memberRows.isEmpty)
          _OrgEmptyCard(image: 'assets/images/glyphs/group.png', text: l.organizationNoMembers)
        else ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 6),
            child: Text(
              l.organizationMembersHint,
              style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
            ),
          ),
          for (final m in d.memberRows) ...[
            const SizedBox(height: 10),
            OrgMemberTile(
              key: ValueKey('member-${m.userId}-${m.name}'),
              member: m,
              onTap: m.userId.isEmpty ? null : () => _openMember(m),
            ),
          ],
        ],
        _addButton(l),
        SectionHeader(title: l.organizationActiveTitle, padding: const EdgeInsets.only(top: 22, bottom: 10)),
        CapsuleFilterBar<_WorkTab?>(
          key: const ValueKey('org-work-filters'),
          value: tab,
          semanticLabel: l.organizationActiveTitle,
          onChanged: (t) => setState(() => _tab = t),
          items: [
            CapsuleFilter<_WorkTab?>(value: null, label: l.commonAll, count: total),
            for (final t in _WorkTab.values)
              CapsuleFilter<_WorkTab?>(value: t, label: label(t), count: works(t).length),
          ],
        ),
        FilterSwitcher(
          filterKey: tab ?? 'all',
          child: tab != null
              ? _WorkList(items: works(tab))
              : (total == 0
                    ? const _WorkList(items: [])
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final t in _WorkTab.values)
                            if (works(t).isNotEmpty) ...[
                              Padding(
                                padding: const EdgeInsets.fromLTRB(2, 16, 2, 0),
                                child: Semantics(
                                  header: true,
                                  child: Text(
                                    '${label(t)}\u00A0· ${works(t).length}',
                                    style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                                  ),
                                ),
                              ),
                              _WorkList(items: works(t)),
                            ],
                        ],
                      )),
        ),
      ],
    );
  }

  Widget _members(BuildContext context, List<OrgMember> members) {
    final l = AppLocalizations.of(context);
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(16, 4, 16, 28 + MediaQuery.paddingOf(context).bottom),
      children: [
        StateBar(icon: AppIcons.info, title: '', text: l.organizationNotOwnerNote, tone: StateBarTone.neutral),
        SectionHeader(
          title: '${l.organizationMembers} · ${members.length}',
          padding: const EdgeInsets.only(top: 22, bottom: 6),
        ),
        if (members.isEmpty)
          _OrgEmptyCard(image: 'assets/images/glyphs/group.png', text: l.organizationNoMembers)
        else
          for (final m in members) ...[const SizedBox(height: 10), OrgPlainMemberTile(member: m)],
        _addButton(l),
      ],
    );
  }
}

/// Faol ishlar ro'yxati (bo'sh — izoh).
class _WorkList extends StatelessWidget {
  const _WorkList({required this.items});

  final List<OrgWorkItem> items;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    if (items.isEmpty) {
      return Padding(
        padding: const EdgeInsets.only(top: 12),
        child: _OrgEmptyCard(image: 'assets/images/statuses/work.png', text: l.organizationNoWorks),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final w in items) ...[const SizedBox(height: 10), OrgWorkRow(key: ValueKey('${w.kind}-${w.id}'), item: w)],
      ],
    );
  }
}

class _DashboardSkeleton extends StatelessWidget {
  const _DashboardSkeleton();

  @override
  Widget build(BuildContext context) => ListView(
    physics: const NeverScrollableScrollPhysics(),
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
    children: [
      const Skeleton(height: 110, radius: 18),
      const SizedBox(height: 26),
      const Skeleton(width: 150, height: 18),
      for (var i = 0; i < 3; i++) ...[const SizedBox(height: 12), const Skeleton(height: 120, radius: 18)],
    ],
  );
}

/// Bo'sh holat — glifli oq karta (yolg'iz kulrang matn o'rniga).
class _OrgEmptyCard extends StatelessWidget {
  const _OrgEmptyCard({required this.image, required this.text});

  final String image;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppCard(
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(child: TintedGlyph(image: image, size: 40)),
          const SizedBox(height: 10),
          FitText(
            text,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium!.copyWith(color: theme.colorScheme.onSurfaceVariant, height: 1.4),
          ),
        ],
      ),
    );
  }
}
