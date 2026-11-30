import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/l10n/server_text.dart';
import 'package:tezkor_himoya_app/core/session/role_policy.dart';
import 'package:tezkor_himoya_app/core/session/session_controller.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/widgets/fit_text.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/dialogs.dart';
import 'package:tezkor_himoya_app/core/widgets/empty_view.dart';
import 'package:tezkor_himoya_app/core/widgets/error_view.dart';
import 'package:tezkor_himoya_app/core/widgets/fade_slide_in.dart';
import 'package:tezkor_himoya_app/core/widgets/inline_action.dart';
import 'package:tezkor_himoya_app/core/widgets/skeleton.dart';
import 'package:tezkor_himoya_app/core/widgets/tinted_glyph.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';
import 'package:tezkor_himoya_app/core/widgets/help_action.dart';
import 'package:tezkor_himoya_app/features/seller/data/org/models/organization.dart';
import 'package:tezkor_himoya_app/features/seller/logic/org/org_providers.dart';
import 'package:tezkor_himoya_app/features/seller/ui/org/organization_form_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/org/organization_screen.dart';
import 'package:tezkor_himoya_app/features/seller/ui/org/widgets/org_labels.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/cabinet_bottom_bar.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/cabinet_style.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/profile_options.dart';

/// "Mening tashkilotim" (web `OrganizationsPanel`, advokat tashkiloti egasi;
/// rol siyosati `organization` sahifasini ochsa): tashkilotlar ro'yxati
/// (`GET /organizations` — egasi bo'lganlari) va pastda yopishgan "Yangi
/// tashkilot" (alohida sahifadagi forma → `POST /organizations`).
///
/// Har tashkilot — bitta oq karta: nomi, hudud · STIR, tasdiq holati (ko'k —
/// tasdiqlangan, kulrang — tekshiruvda) va bitta yo'l: egasiga "Boshqaruv
/// paneli", boshqalarga "A'zolar" — ikkalasi ham [OrganizationScreen] ni
/// ochadi (ega bo'lmasa u faqat a'zolarni ko'rsatadi). Rol siyosati yopgan
/// bo'lsa so'rov yuborilmaydi.
class OrganizationsScreen extends ConsumerStatefulWidget {
  const OrganizationsScreen({super.key});

  @override
  ConsumerState<OrganizationsScreen> createState() => _OrganizationsScreenState();
}

class _OrganizationsScreenState extends ConsumerState<OrganizationsScreen> {
  /// Yaratish 403 bilan rad etildi — tugma yashiriladi (web `createDenied`).
  bool _createDenied = false;

  Future<void> _create() async {
    final l = AppLocalizations.of(context);
    final result = await Navigator.of(context)
        .push<OrganizationFormResult>(MaterialPageRoute(builder: (_) => const OrganizationFormScreen()));
    if (!mounted || result == null) return;
    if (result.denied) {
      setState(() => _createDenied = true);
      return;
    }
    if (result.organization != null) showSnack(context, l.organizationCreated);
  }

  void _open(Organization o) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => OrganizationScreen(orgId: o.id)));

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final closed = ref.watch(sessionProvider.select((s) => s.policy.hides(PageIds.organization)));
    return Scaffold(
      appBar: AppBar(
        actions: const [HelpAction()],
        centerTitle: false,
        title: FittedBox(fit: BoxFit.scaleDown, child: Text(l.organizationListTitle, maxLines: 1)),
      ),
      body: closed ? EmptyView(icon: AppIcons.duoLock, message: l.commonPageClosed) : _body(context),
    );
  }

  Widget _body(BuildContext context) {
    final l = AppLocalizations.of(context);
    final userId = ref.watch(sessionProvider.select((s) => s.user?.id ?? ''));
    final async = ref.watch(organizationsProvider);
    final bottom = MediaQuery.paddingOf(context).bottom;
    final addBar = _createDenied
        ? null
        : CabinetBottomBar(
            child: WideButton(label: l.organizationCreate, icon: AppIcons.add, onPressed: _create),
          );
    return async.when(
      skipLoadingOnRefresh: true,
      skipLoadingOnReload: true,
      skipError: true,
      loading: () => const _ListSkeleton(),
      error: (e, _) => Padding(
        padding: EdgeInsets.only(bottom: bottom),
        child: ErrorView(error: e, onRetry: () => ref.invalidate(organizationsProvider)),
      ),
      data: (orgs) {
        final mine = orgs.where((o) => o.ownedBy(userId)).toList();
        final list = mine.isEmpty
            ? LayoutBuilder(
                builder: (context, c) => RefreshIndicator.adaptive(
                  onRefresh: () => ref.read(organizationsProvider.notifier).refresh(),
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: c.maxHeight),
                      child: Center(
                        child: EmptyView(
                          icon: AppIcons.duoBuildings,
                          title: l.organizationEmpty,
                          message: l.organizationEmptyText,
                        ),
                      ),
                    ),
                  ),
                ),
              )
            : RefreshIndicator.adaptive(
                onRefresh: () => ref.read(organizationsProvider.notifier).refresh(),
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Text(
                        l.organizationLead,
                        style: Theme.of(context).textTheme.bodyMedium
                            ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
                      ),
                    ),
                    for (final (i, o) in mine.indexed) ...[
                      const SizedBox(height: 12),
                      FadeSlideIn(
                        key: ValueKey('org-${o.id}'),
                        delay: staggerOf(i),
                        child: _OrgCard(org: o, owner: o.ownerUserId == userId, onOpen: () => _open(o)),
                      ),
                    ],
                  ],
                ),
              );
        return Column(
          children: [
            Expanded(child: list),
            ?addBar,
          ],
        );
      },
    );
  }
}

/// Bitta tashkilot kartasi.
class _OrgCard extends StatelessWidget {
  const _OrgCard({required this.org, required this.owner, required this.onOpen});

  final Organization org;
  final bool owner;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final blue = dark ? Color.lerp(cs.primary, cs.onPrimaryContainer, 0.35)! : cs.primary;
    final muted = theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant, height: 1.35);
    final meta = joinFacts([
      if (org.region.isNotEmpty) regionLabel(l, org.region),
      if (org.inn.isNotEmpty) '${l.organizationInn}\u00a0${org.inn}',
    ]);
    return AppCard(
      onTap: onOpen,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Fonsiz ko'k glif (`glyphs/organization.png`), qora Phosphor emas.
              const Padding(
                padding: EdgeInsets.only(top: 2),
                child: TintedGlyph(icon: AppIcons.organization, size: 30),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      org.name.isNotEmpty ? serverText(context, org.name) : l.organizationTitle,
                      style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700, height: 1.25),
                    ),
                    if (meta.isNotEmpty) ...[const SizedBox(height: 2), Text(meta, style: muted)],
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(
                          org.verified ? AppIcons.shieldCheck : AppIcons.hourglass,
                          size: 15,
                          color: org.verified ? blue : cs.onSurfaceVariant,
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: FitText(
                            orgStatusLabel(context, org.verificationStatus),
                            minScale: 0.75,
                            style: theme.textTheme.labelMedium!.copyWith(
                              color: org.verified ? blue : cs.onSurfaceVariant,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          InlineAction(
            label: owner ? l.organizationManage : l.organizationMembers,
            icon: owner ? AppIcons.chartBar : AppIcons.people,
            expand: true,
            onPressed: onOpen,
          ),
        ],
      ),
    );
  }
}

class _ListSkeleton extends StatelessWidget {
  const _ListSkeleton();

  @override
  Widget build(BuildContext context) => ListView(
    physics: const NeverScrollableScrollPhysics(),
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
    children: [
      const Skeleton(width: 260),
      for (var i = 0; i < 2; i++) ...[const SizedBox(height: 12), const Skeleton(height: 150, radius: 18)],
    ],
  );
}
