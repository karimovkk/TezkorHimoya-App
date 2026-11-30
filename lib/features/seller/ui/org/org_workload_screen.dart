import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/app_select_field.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/empty_view.dart';
import 'package:tezkor_himoya_app/core/widgets/error_view.dart';
import 'package:tezkor_himoya_app/core/widgets/inline_action.dart';
import 'package:tezkor_himoya_app/core/widgets/select_sheet.dart';
import 'package:tezkor_himoya_app/core/widgets/skeleton.dart';
import 'package:tezkor_himoya_app/core/widgets/help_action.dart';
import 'package:tezkor_himoya_app/features/seller/logic/org/org_workload_controller.dart';
import 'package:tezkor_himoya_app/features/seller/logic/org/organization_controller.dart';
import 'package:tezkor_himoya_app/features/seller/ui/org/widgets/org_labels.dart';
import 'package:tezkor_himoya_app/features/seller/ui/org/widgets/org_work_row.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/page_title.dart';

/// "Ish yuklamasi" — alohida sahifa (web `OwnerWorkload`): tashkilot
/// a'zolarining hamma ishlari, a'zo va holat bo'yicha filtr (tanlash
/// oynalari), jami soni va 50 tadan "Ko'proq yuklash".
class OrgWorkloadScreen extends StatelessWidget {
  const OrgWorkloadScreen({super.key, required this.orgId});

  final String orgId;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(actions: const [HelpAction()], title: PageTitle(l.organizationWorkload)),
      body: OrgWorkloadView(orgId: orgId),
    );
  }
}

/// Ish yuklamasi ro'yxati — sahifada ham, a'zo sahifasida ham ([memberId]
/// berilsa — a'zo filtri qulflangan, faqat holat filtri).
class OrgWorkloadView extends ConsumerWidget {
  const OrgWorkloadView({super.key, required this.orgId, this.memberId = ''});

  final String orgId;
  final String memberId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final key = (orgId: orgId, memberId: memberId);
    final async = ref.watch(orgWorkloadProvider(key));
    final ctrl = ref.read(orgWorkloadProvider(key).notifier);
    // A'zolar — egasi sahifasidan (a'zo filtri uchun; yuklanmagan bo'lsa — faqat "Barcha a'zolar").
    final view = memberId.isEmpty ? ref.watch(organizationProvider(orgId)).value : null;
    final members = view is OwnerOrgView
        ? view.dashboard.memberRows.where((m) => m.userId.isNotEmpty).toList()
        : const [];
    final state = async.value;
    final bottom = MediaQuery.paddingOf(context).bottom;
    final filters = Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (memberId.isEmpty) ...[
            AppSelectField<String>(
              value: state?.member ?? '',
              label: l.organizationFilterMember,
              prefixIcon: AppIcons.person,
              fitValue: true,
              options: [
                SelectOption(value: '', label: l.organizationAllMembers),
                for (final m in members) SelectOption(value: m.userId, label: m.name.isNotEmpty ? m.name : m.userId),
              ],
              onChanged: (v) => ctrl.setMember(v ?? ''),
            ),
            const SizedBox(height: 10),
          ],
          AppSelectField<String>(
            value: state?.status ?? '',
            label: l.organizationFilterStatus,
            prefixIcon: AppIcons.checklist,
            fitValue: true,
            options: [
              SelectOption(value: '', label: l.organizationAllStatuses),
              for (final s in orgWorkStatuses) SelectOption(value: s, label: orgWorkStatusLabel(context, s)),
            ],
            onChanged: (v) => ctrl.setStatus(v ?? ''),
          ),
        ],
      ),
    );
    Future<void> more() async {
      try {
        await ctrl.loadMore();
      } catch (e) {
        if (context.mounted) showErrorSnack(context, e);
      }
    }

    final Widget body;
    if (state == null && async.hasError) {
      final e = async.error;
      body = e is ApiError && e.isRouteMissing
          ? EmptyView(icon: AppIcons.duoBuildings, message: l.commonComingSoon)
          : e is ApiError && e.isForbidden
          ? EmptyView(icon: AppIcons.duoLock, message: l.commonForbidden)
          : ErrorView(error: e, onRetry: () => ref.invalidate(orgWorkloadProvider(key)));
    } else if (state == null || (async.isLoading && !async.hasValue)) {
      body = ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          for (var i = 0; i < 3; i++) ...[const SizedBox(height: 10), const Skeleton(height: 96, radius: 18)],
        ],
      );
    } else {
      body = RefreshIndicator.adaptive(
        onRefresh: () async {
          ref.invalidate(orgWorkloadProvider(key));
          try {
            await ref.read(orgWorkloadProvider(key).future);
          } catch (_) {
            // Xato — ro'yxatning o'zida.
          }
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(16, 4, 16, 24 + bottom),
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                l.organizationTotal(state.total),
                style: theme.textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
              ),
            ),
            if (state.items.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 24),
                child: EmptyView(icon: AppIcons.duoBriefcase, message: l.organizationNoWorks),
              ),
            for (final w in state.items) ...[
              const SizedBox(height: 10),
              OrgWorkRow(key: ValueKey('${w.kind}-${w.id}'), item: w),
            ],
            if (state.hasMore) ...[
              const SizedBox(height: 14),
              InlineAction(
                label: l.commonLoadMore,
                icon: AppIcons.refresh,
                chevron: false,
                expand: true,
                busy: state.loadingMore,
                onPressed: more,
              ),
            ],
          ],
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        filters,
        Expanded(child: body),
      ],
    );
  }
}
