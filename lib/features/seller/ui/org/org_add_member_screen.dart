import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/l10n/gen/app_localizations.dart';
import 'package:tezkor_himoya_app/core/network/api_error.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/utils/error_text.dart';
import 'package:tezkor_himoya_app/core/utils/phone_format.dart';
import 'package:tezkor_himoya_app/core/widgets/app_card.dart';
import 'package:tezkor_himoya_app/core/widgets/app_text_field.dart';
import 'package:tezkor_himoya_app/core/widgets/empty_view.dart';
import 'package:tezkor_himoya_app/core/widgets/error_view.dart';
import 'package:tezkor_himoya_app/core/widgets/inline_action.dart';
import 'package:tezkor_himoya_app/core/widgets/person_avatar.dart';
import 'package:tezkor_himoya_app/core/widgets/skeleton.dart';
import 'package:tezkor_himoya_app/core/widgets/state_bar.dart';
import 'package:tezkor_himoya_app/core/widgets/wide_button.dart';
import 'package:tezkor_himoya_app/core/widgets/help_action.dart';
import 'package:tezkor_himoya_app/features/seller/data/org/models/org_lawyer.dart';
import 'package:tezkor_himoya_app/features/seller/data/org/models/org_member.dart';
import 'package:tezkor_himoya_app/features/seller/logic/cabinet/service_groups.dart';
import 'package:tezkor_himoya_app/features/seller/logic/org/org_providers.dart';
import 'package:tezkor_himoya_app/features/seller/logic/org/organization_controller.dart';
import 'package:tezkor_himoya_app/features/seller/ui/org/widgets/org_labels.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/cabinet_bottom_bar.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/page_title.dart';
import 'package:tezkor_himoya_app/features/seller/ui/widgets/cabinet/profile_options.dart';

/// [OrgAddMemberScreen] natijasi.
enum OrgAddMemberResult { added, denied }

/// "A'zo qo'shish" — alohida sahifa (web `OrganizationsPanel` a'zo formasi):
/// mutaxassislar ro'yxati (`GET /lawyers`, ism yoki telefon bo'yicha ilovada
/// qidiriladi; tashkilotdagilar ko'rsatilmaydi), bittasi tanlanadi, lavozim
/// (ixtiyoriy) → `POST /organizations/{id}/members {user_id, title?}`.
/// Telefon yashirilgan ko'rinishda. 403 — bu hisob a'zo qo'sha olmaydi.
class OrgAddMemberScreen extends ConsumerStatefulWidget {
  const OrgAddMemberScreen({super.key, required this.orgId});

  final String orgId;

  @override
  ConsumerState<OrgAddMemberScreen> createState() => _OrgAddMemberScreenState();
}

class _OrgAddMemberScreenState extends ConsumerState<OrgAddMemberScreen> {
  final _query = TextEditingController();
  final _title = TextEditingController();
  OrgLawyer? _picked;
  bool _sending = false;
  bool _tried = false;
  String _error = '';

  /// Bir vaqtda ko'rsatiladigan eng ko'p qator (qolgani — qidiruv bilan).
  static const _shown = 60;

  @override
  void dispose() {
    _query.dispose();
    _title.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final picked = _picked;
    setState(() {
      _tried = true;
      _error = '';
    });
    if (picked == null) return;
    setState(() => _sending = true);
    try {
      await ref
          .read(organizationProvider(widget.orgId).notifier)
          .addMember(OrgMemberInput(userId: picked.userId, title: _title.text));
      if (mounted) Navigator.of(context).pop(OrgAddMemberResult.added);
    } catch (e) {
      if (!mounted) return;
      if (e is ApiError && e.isForbidden && !e.isRoleDenied) {
        Navigator.of(context).pop(OrgAddMemberResult.denied);
        return;
      }
      final l = AppLocalizations.of(context);
      final text = errorText(context, e);
      setState(() => _error = [l.organizationAddFailed, if (text.isNotEmpty) text].join('. '));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final async = ref.watch(orgLawyersProvider);
    final view = ref.watch(organizationProvider(widget.orgId)).value;
    final taken = view is OwnerOrgView ? {for (final m in view.dashboard.memberRows) m.userId} : const <String>{};
    final picked = _picked;
    return Scaffold(
      appBar: AppBar(actions: const [HelpAction()], title: PageTitle(l.organizationAddMember)),
      bottomNavigationBar: CabinetBottomBar(
        child: WideButton(
          label: l.organizationAddMember,
          icon: AppIcons.personAdd,
          busy: _sending,
          onPressed: _sending ? null : _submit,
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          Text(l.organizationAddPickTitle, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          if (picked != null) ...[
            _LawyerRow(lawyer: picked, selected: true),
            const SizedBox(height: 8),
            InlineAction(
              label: l.organizationAddChange,
              icon: AppIcons.refresh,
              chevron: false,
              onPressed: _sending ? null : () => setState(() => _picked = null),
            ),
          ] else ...[
            AppTextField(
              controller: _query,
              hint: l.organizationAddSearch,
              prefix: const Icon(AppIcons.search, size: 20),
              textInputAction: TextInputAction.search,
              onChanged: (_) => setState(() {}),
            ),
            if (_tried)
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
                child: Text(l.organizationAddPickRequired, style: theme.textTheme.bodySmall?.copyWith(color: cs.error)),
              ),
            const SizedBox(height: 8),
            async.when(
              loading: () => Column(
                children: [
                  for (var i = 0; i < 3; i++) ...[const SizedBox(height: 10), const Skeleton(height: 72, radius: 18)],
                ],
              ),
              error: (e, _) => ErrorView(error: e, onRetry: () => ref.invalidate(orgLawyersProvider)),
              data: (all) {
                final q = _query.text;
                final digits = q.replaceAll(RegExp(r'\D'), '');
                final found = all
                    .where((x) => !taken.contains(x.userId))
                    .where((x) => matchesQuery(x.name, q) || (digits.length >= 3 && x.phone.contains(digits)))
                    .take(_shown)
                    .toList();
                if (found.isEmpty) return EmptyView(icon: AppIcons.duoSearch, message: l.organizationAddEmpty);
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final x in found) ...[
                      const SizedBox(height: 10),
                      _LawyerRow(
                        key: ValueKey(x.userId),
                        lawyer: x,
                        onTap: () => setState(() {
                          _picked = x;
                          _tried = false;
                        }),
                      ),
                    ],
                  ],
                );
              },
            ),
          ],
          const SizedBox(height: 22),
          AppTextField(
            controller: _title,
            label: '${l.organizationAddRole} (${l.organizationOptional})',
            hint: l.organizationAddRoleHint,
            textCapitalization: TextCapitalization.sentences,
          ),
          if (_error.isNotEmpty) ...[
            const SizedBox(height: 16),
            StateBar(icon: AppIcons.warning, title: '', text: _error, tone: StateBarTone.danger),
          ],
        ],
      ),
    );
  }
}

/// Mutaxassis qatori: avatar, ism, yashirilgan telefon, turi · hudud;
/// tanlangani — ko'k chegara va "✓".
class _LawyerRow extends StatelessWidget {
  const _LawyerRow({super.key, required this.lawyer, this.selected = false, this.onTap});

  final OrgLawyer lawyer;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final x = lawyer;
    final muted = theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant, height: 1.35);
    final facts = joinFacts([
      orgSellerTypeLabel(context, x.sellerType),
      if (x.region.isNotEmpty) regionLabel(l, x.region),
    ]);
    final card = AppCard(
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
      child: Row(
        children: [
          PersonAvatar(name: x.name, size: 40),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  x.name.isNotEmpty ? x.name : l.organizationStatusMember,
                  style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                ),
                if (x.phone.isNotEmpty) Text(maskUzPhone(x.phone), style: muted),
                if (facts.isNotEmpty) Text(facts, style: muted),
              ],
            ),
          ),
          if (selected) Icon(AppIcons.check, color: cs.primary),
        ],
      ),
    );
    if (!selected) return card;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: cs.primary, width: 1.6),
      ),
      child: card,
    );
  }
}
