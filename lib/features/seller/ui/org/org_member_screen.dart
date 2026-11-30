import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/capsule_filter_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/empty_view.dart';
import 'package:tezkor_himoya_app/core/widgets/filter_switcher.dart';
import 'package:tezkor_himoya_app/core/widgets/person_avatar.dart';
import 'package:tezkor_himoya_app/core/widgets/skeleton.dart';
import 'package:tezkor_himoya_app/core/widgets/help_action.dart';
import 'package:tezkor_himoya_app/features/seller/data/cabinet/models/managed_services.dart';
import 'package:tezkor_himoya_app/features/seller/data/org/models/owner_dashboard.dart';
import 'package:tezkor_himoya_app/features/seller/logic/org/organization_controller.dart';
import 'package:tezkor_himoya_app/features/seller/ui/org/org_workload_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/org/widgets/org_labels.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/managed_services_view.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/page_title.dart';

enum _MemberTab { services, workload }

/// Tashkilot a'zosi sahifasi (web `OrgMemberPage`) — egasi rejimida: tepada
/// a'zo (avatar, ism, turi, tasdiq, reyting, lavozim) va ish yuki bitta
/// qatorda; kapsula filtr "Xizmatlar · Ish yuki":
/// - Xizmatlar — "Xizmatlarim" ro'yxatining o'zi a'zo nomidan
///   (`/organizations/{org}/members/{m}/services/*`): holat, o'chirish;
///   qoidalarni a'zo o'zi qabul qiladi (izoh); darvoza yo'q;
/// - Ish yuki — shu a'zoning ishlari (a'zo filtri qulflangan).
class OrgMemberScreen extends ConsumerStatefulWidget {
  const OrgMemberScreen({super.key, required this.orgId, required this.memberId});

  final String orgId;
  final String memberId;

  @override
  ConsumerState<OrgMemberScreen> createState() => _OrgMemberScreenState();
}

class _OrgMemberScreenState extends ConsumerState<OrgMemberScreen> {
  _MemberTab _tab = _MemberTab.services;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final async = ref.watch(organizationProvider(widget.orgId));
    final view = async.value;
    final member = view is OwnerOrgView ? view.dashboard.memberOf(widget.memberId) : null;
    final loaded = view != null || async.hasError;
    final scope = ServiceScope.member(orgId: widget.orgId, memberId: widget.memberId);
    final notFound = view is OwnerOrgView && member == null;
    return Scaffold(
      appBar: AppBar(
        actions: const [HelpAction()],
        title: PageTitle(member?.name.isNotEmpty == true ? member!.name : l.organizationMemberKicker),
      ),
      body: notFound
          ? EmptyView(
              icon: AppIcons.duoUsers,
              title: l.organizationMemberNotFound,
              message: l.organizationMemberNotFoundText,
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                  child: member != null
                      ? _MemberHead(member: member)
                      : (loaded ? const SizedBox.shrink() : const Skeleton(height: 84, radius: 18)),
                ),
                // Ko'rinish tanlovi (ikki bo'lim — filtr emas): bitta qator, almashganda silliq.
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: CapsuleFilterBar<_MemberTab>(
                    value: _tab,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    onChanged: (t) => setState(() => _tab = t),
                    items: [
                      CapsuleFilter(value: _MemberTab.services, label: l.organizationTabServices),
                      CapsuleFilter(value: _MemberTab.workload, label: l.organizationTabWorkload),
                    ],
                  ),
                ),
                Expanded(
                  child: FilterSwitcher(
                    filterKey: _tab,
                    child: KeyedSubtree(
                      key: ValueKey(_tab),
                      child: switch (_tab) {
                        _MemberTab.services => ManagedServicesView(
                          scope: scope,
                          fallback: EmptyView(icon: AppIcons.duoLock, message: l.commonForbidden),
                        ),
                        _MemberTab.workload => OrgWorkloadView(orgId: widget.orgId, memberId: widget.memberId),
                      },
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

/// A'zo boshi: avatar, ism, turi · tasdiq · reyting · lavozim, ish yuki va izoh.
class _MemberHead extends StatelessWidget {
  const _MemberHead({required this.member});

  final OrgMemberRow member;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final blue = dark ? Color.lerp(cs.primary, cs.onPrimaryContainer, 0.35)! : cs.primary;
    final m = member;
    final muted = theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant, height: 1.35);
    final type = orgSellerTypeLabel(context, m.sellerType);
    final title = m.title.isNotEmpty ? serverText(context, m.title) : '';
    final facts = joinFacts([type, if (title.toLowerCase() != type.toLowerCase()) title]);
    final rating = (m.rating * 10).round() / 10;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PersonAvatar(name: m.name, size: 52),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l.organizationMemberKicker, style: muted),
              Text(
                m.name.isNotEmpty ? m.name : l.organizationStatusMember,
                style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
              if (facts.isNotEmpty) Text(facts, style: muted),
              const SizedBox(height: 4),
              Wrap(
                spacing: 12,
                runSpacing: 2,
                children: [
                  if (m.verificationStatus.isNotEmpty)
                    FitText(
                      orgVerificationLabel(context, m.verificationStatus),
                      minScale: 0.75,
                      style: theme.textTheme.labelMedium!.copyWith(
                        color: m.verified ? blue : cs.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  if (m.rated)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(AppIcons.starFill, size: 15, color: AppColors.rating(cs)),
                        const SizedBox(width: 3),
                        Text(
                          keepTogether(
                            '${lang == 'en' ? '$rating' : '$rating'.replaceAll('.', ',')} · ${m.reviewsCount}',
                          ),
                          style: theme.textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w700),
                        ),
                      ],
                    )
                  else
                    Text(
                      l.organizationUnrated,
                      style: theme.textTheme.labelMedium?.copyWith(color: cs.onSurfaceVariant),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                keepTogether(
                  l.organizationMemberLoad(m.workload.activeOrders, m.workload.activeCases, m.workload.urgentRequests),
                ),
                style: muted,
              ),
              const SizedBox(height: 4),
              Text(l.organizationServicesLead, style: muted),
            ],
          ),
        ),
      ],
    );
  }
}
